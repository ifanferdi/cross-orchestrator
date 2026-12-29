require 'yaml'
require 'tmpdir'
require 'optparse'
require_relative 'usage'
require_relative 'resolve_skills'

workspace = nil
preview = false
usage_dir = nil
effort_override = nil
skills = false
contexts = []
options = OptionParser.new do |parser|
  parser.banner = 'dispatch.rb ROLE [PROFILE [MODEL]] [--workspace DIR] [--dry-run]'
  parser.on('--workspace DIR') { |dir| workspace = File.realpath(dir) }
  parser.on('--effort LEVEL', %w[low medium high]) { |level| effort_override = level }
  parser.on('--usage-dir DIR') { |dir| usage_dir = File.expand_path(dir) }
  parser.on('--context NAME') { |name| contexts << name }
  parser.on('--skills') { skills = true }
  parser.on('--dry-run') { preview = true }
end
options.parse!
abort options.to_s unless (1..3).cover?(ARGV.size)
role, profile, override = ARGV
root = File.expand_path('~/.agents/cross-orchestrator-repo/agents')
config = YAML.safe_load(File.read(File.join(root, 'routing.yaml')))
route = config.fetch('roles').fetch(role)
prompt = File.read(File.expand_path(route.fetch('prompt_file'), root)).split(/^---\s*$\n/, 3).fetch(2)
if profile && profile.downcase != route['platform']
  route = route.merge(config.fetch('profiles').fetch(profile.downcase))
end
model = override || route['model']
abort 'Supply an exact model ID' unless model && model.match?(/\A[[:alnum:]][[:alnum:]_.:\/#-]*\z/)
runner = route.fetch('platform')
effort = effort_override || route.fetch('reasoning_effort')
target = route.fetch('output_target', 200)
sandbox = workspace ? route.fetch('sandbox') : 'read-only'
abort 'Expected a workspace directory' if workspace && !File.directory?(workspace)
abort 'Workspace unsupported for this runner' if workspace && !%w[codex omp antigravity opencode].include?(runner)
provider = %w[omp opencode].include?(runner) && model.include?('/') ? model.split('/').first : route.fetch('provider')
report = {role: role, runner: runner, provider: provider, model: model, effort: effort, output_target: target, scope: workspace || 'text', sandbox: sandbox}
if preview
  puts JSON.generate(report)
  exit
end
if workspace
  default_contexts = {'worker' => 'coding', 'worker-small' => 'coding', 'default' => 'coding', 'reviewer' => 'change-review', 'debugger' => 'diagnosis', 'designer' => 'ui'}
  contexts << default_contexts[role] if default_contexts[role] && !contexts.include?(default_contexts[role])
end
resolved_skills = {}
unless contexts.empty?
  manifest = YAML.safe_load(File.read(File.join(__dir__, 'skill-dependencies.yml')))
  allowed = manifest.fetch('roles').fetch(role).values.uniq
  unknown = contexts - allowed
  abort "Unsupported contexts: #{unknown.join(', ')}" unless unknown.empty?
  skill_root = File.expand_path('~/.agents/skills')
  roots = [workspace && File.join(workspace, '.agents/skills'), skill_root, File.expand_path('~/.codex/skills')].compact
  begin
    resolved_skills = SkillResolver.new(manifest, roots: roots, install_root: skill_root).resolve(role, contexts)
  rescue StandardError => e
    abort "Skill preparation failed: #{e.message}"
  end
end
task = STDIN.read.strip
abort 'Assignment required on stdin' if task.empty?
scope = workspace ? "Work only in the assigned workspace. Access: #{sandbox}. Follow local instructions." : 'Self-contained task. No tools or file access. Return text only.'
message = "#{prompt}\n#{scope} Complete this assignment directly without delegating. Target #{target} tokens. Expand for failures or critical decisions. Link logs instead of quoting them.\n#{task}"
lean = !workspace && !skills
if lean && %w[antigravity codex opencode].include?(runner)
  message = "#{prompt.strip}\nText only. No tools or delegation. Aim for #{target} tokens.\n#{task}"
end
unless resolved_skills.empty?
  if workspace
    message += "\nApply these skills; read their SKILL.md and referenced files: " + resolved_skills.values.join(', ')
  else
    message += "\nApply these skill instructions to this self-contained task:\n" + resolved_skills.map { |name, path| "## #{name}\n#{File.read(path)}" }.join("\n")
  end
end
environment = {}
args = case runner
when 'codex'
  flags = ['--no-subagents']
  if lean
    features = %w[apps plugins memories shell_tool image_generation browser_use computer_use goals]
    features.each { |name| flags += ['--disable', name] }
    flags += ['--enable', 'skip_host_skill_discovery', '-c', 'web_search="disabled"']
  end
  ['codex', 'exec', *flags, '--ephemeral', '--ignore-user-config', '--skip-git-repo-check',
   '--sandbox', sandbox, '--model', model, '-c', "model_reasoning_effort=#{effort.inspect}", message]
when 'omp'
  flags = ['--no-tools']
  if workspace
    tools = sandbox == 'read-only' ? 'read,grep,find' : 'read,grep,find,edit,write'
    flags += ['--tools', tools]
  else
    flags << '--no-context-files'
  end
  flags << '--no-skills' unless skills || workspace
  ['omp', '--no-session', '--thinking', effort, *flags, '--model', model, '-p', message]
when 'opencode'
  agent = sandbox == 'workspace-write' ? 'build' : 'plan'
  if lean
    environment['OPENCODE_DISABLE_CLAUDE_CODE_SKILLS'] = '1'
    config = JSON.parse(ENV.fetch('OPENCODE_CONFIG_CONTENT', '{}'))
    agent = 'cross-text'
    config['agent'] ||= {}
    config['agent'][agent] = {'mode'=>'primary', 'description'=>'Self-contained text tasks', 'permission'=>{'*'=>'deny'}, 'steps'=>2}
    environment['OPENCODE_CONFIG_CONTENT'] = JSON.generate(config)
  end
  ['opencode', 'run', *(lean ? ['--standalone'] : []), '--agent', agent, '--model', model, message]
when 'antigravity'
  mode = sandbox == 'workspace-write' ? 'accept-edits' : 'plan'
  flags = ['--mode', mode]
  if lean
    flags = ['--disable-slash-commands', '--effort', effort, '--settings', '{"permissions":{"deny":["*"]}}']
  end
  ['agy', *flags, '--sandbox', '--model', model, '--print-timeout', '60s', '-p', message]
when 'claude'
  ['claude', '-p', '--tools', '', '--model', model, message]
else
  abort "Unsupported runner #{runner}"
end
warn "Requested #{JSON.generate(report)}"
def run_child(environment, args, dir, usage_dir, report)
  if usage_dir
    flags = {'omp'=>%w[--mode json], 'codex'=>%w[--json], 'opencode'=>%w[--format json],
             'antigravity'=>%w[--output-format json], 'claude'=>%w[--output-format json]}
    offset = %w[codex opencode].include?(report[:runner]) ? 2 : 1
    args.insert(offset, *flags.fetch(report[:runner]))
    usage = Usage.new
    IO.popen(environment, args, chdir: dir, in: File::NULL) do |stream|
      stream.each_line { |line| usage.consume(line) }
    end
    status = $?
    ok = status.success? && !usage.answer.to_s.strip.empty? && !usage.error
    usage.save(usage_dir, report.slice(:role, :runner, :model, :effort).merge(success: ok))
    warn usage.error.to_s[0,400] if usage.error
    abort 'No usable child result' unless ok
    puts usage.answer
    return
  end
  success = system(environment, *args, chdir: dir, in: File::NULL)
  abort "Runner unavailable: #{args.first}" if success.nil?
  exit($?.exitstatus || 1) unless success
end
if workspace
  run_child(environment, args, workspace, usage_dir, report)
else
  Dir.mktmpdir('cross-role-') { |dir| run_child(environment, args, dir, usage_dir, report) }
end
