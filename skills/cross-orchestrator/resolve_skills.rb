require 'yaml'
require 'json'
require 'fileutils'
require 'optparse'

class SkillResolver
  def initialize(manifest, roots:, install_root:, install: true, runner: nil, project: nil)
    @manifest = manifest
    @roots = roots
    @install_root = install_root
    @install = install
    @project = project
    @runner = runner || ->(args, dir) { system(*args, chdir: dir, out: $stderr) }
  end

  def find_skill(name)
    @roots.map { |root| File.join(root, name, 'SKILL.md') }.find { |path| File.file?(path) && File.size?(path) }
  end

  def resolve(role, contexts)
    selections = @manifest.fetch('roles').fetch(role)
    names = selections.select { |_name, trigger| contexts.include?(trigger) }.keys
    names.each_with_object({}) do |name, result|
      path = find_skill(name)
      unless path
        raise "Missing skill #{name}; installation disabled" unless @install
        FileUtils.mkdir_p(File.dirname(@install_root))
        File.open(File.join(File.dirname(@install_root), '.cross-skill-install.lock'), 'w', 0600) do |lock|
          lock.flock(File::LOCK_EX)
          path = find_skill(name)
          unless path
            spec = @manifest.fetch('skills').fetch(name)
            if spec.fetch('source') == 'bundled'
              source = File.join(__dir__, 'bundled-skills', name)
              raise "Missing bundled skill #{name}" unless File.file?(File.join(source, 'SKILL.md'))
              dest = File.join(@install_root, name)
              raise "Existing incomplete skill #{dest}; inspect manually" if File.exist?(dest)
              FileUtils.mkdir_p(@install_root)
              FileUtils.cp_r(source, dest)
            else
              command = ['npx', '--yes', 'skills', 'add', spec.fetch('source'), '--skill', name, (@project ? '--project' : '--global'), '--agent', 'universal', '--yes']
              raise "Installation failed for #{name}" unless @runner.call(command, @project || Dir.pwd)
            end
            path = find_skill(name)
            raise "Installed skill missing: #{name}" unless path
          end
        end
      end
      result[name] = File.expand_path(path)
    end
  end

end

if __FILE__ == $PROGRAM_NAME
  options = {contexts: [], install: true}
  parser = OptionParser.new do |p|
    p.banner = 'resolve_skills.rb ROLE --context TRIGGER [--context TRIGGER] [--check]'
    p.on('--context NAME') { |value| options[:contexts] << value }
    p.on('--project DIR') { |value| options[:project] = File.realpath(value) }
    p.on('--check') { options[:install] = false }
  end
  parser.parse!
  abort parser.to_s unless ARGV.size == 1 && !options[:contexts].empty?
  manifest = YAML.safe_load(File.read(File.join(__dir__, 'skill-dependencies.yml')))
  allowed = manifest.fetch('roles').fetch(ARGV.first).values.uniq
  unknown = options[:contexts] - allowed
  abort "Unsupported contexts: #{unknown.join(', ')}" unless unknown.empty?
  target = options[:project] ? File.join(options[:project], '.agents/skills') : File.expand_path('~/.agents/skills')
  roots = [File.join(Dir.pwd, '.agents/skills'), target, File.expand_path('~/.codex/skills')]
  begin
    puts JSON.generate(SkillResolver.new(manifest, roots: roots, install_root: target, install: options[:install], project: options[:project]).resolve(ARGV.first, options[:contexts]))
  rescue StandardError => e
    warn e.message
    exit 1
  end
end
