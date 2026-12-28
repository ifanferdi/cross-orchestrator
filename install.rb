require 'yaml'
require 'fileutils'
require 'tmpdir'

abort 'Usage: ruby install.rb [--check | --update]' unless [[], ['--check'], ['--update']].include?(ARGV)
root = File.expand_path('~/.agents')
skill = 'skills/cross-orchestrator'
roles = YAML.safe_load(File.read(File.join(__dir__, 'agents/routing.yaml'))).fetch('roles')
abort 'Missing roles' unless roles.is_a?(Hash) && !roles.empty?
files = ['agents/routing.yaml']
roles.each do |role, route|
  abort "Invalid role: #{role}" unless role.match?(/\A[a-z-]+\z/) && route['prompt_file'] == "./#{role}.md"
  files << "agents/#{role}.md"
end
Dir.chdir(__dir__) do
  files.concat(Dir.glob("#{skill}/**/*.{rb,md,py,yaml,yml}").sort)
end
abort 'Missing SKILL.md' unless files.include?("#{skill}/SKILL.md")
def destination(root, path)
  path.start_with?('agents/') ? File.join(root, 'cross-orchestrator-repo', path) : File.join(root, path)
end
changes = files.reject do |path|
  source = File.join(__dir__, path)
  dest = destination(root, path)
  abort "Missing package file: #{path}" unless File.file?(source)
  abort "Check destination manually: #{dest}" if File.symlink?(dest) || (File.exist?(dest) && !File.file?(dest))
  File.file?(dest) && FileUtils.compare_file(source, dest)
end
conflicts = changes.select { |path| File.exist?(destination(root, path)) }
unless conflicts.empty?
  puts "Different local files:", conflicts
  abort 'Review before running ruby install.rb --update' unless ARGV.include?('--update')
end
if ARGV.include?('--check')
  abort "Missing files: #{changes.join(', ')}" unless changes.empty?
else
  FileUtils.mkdir_p(root)
  unless conflicts.empty?
    backup = Dir.mktmpdir('cross-backup-', root)
    puts "Backup: #{backup}"
    conflicts.each do |path|
      dest = File.join(backup, path)
      FileUtils.mkdir_p(File.dirname(dest))
      FileUtils.cp(destination(root, path), dest)
    end
  end
  changes.each do |path|
    dest = destination(root, path)
    FileUtils.mkdir_p(File.dirname(dest))
    FileUtils.cp(File.join(__dir__, path), dest)
  end
end
files.each do |path|
  abort "Mismatch: #{path}" unless FileUtils.compare_file(File.join(__dir__, path), destination(root, path))
end
puts "Verified #{files.size} files, #{roles.size} roles. Changed #{changes.size}."
%w[codex omp agy opencode claude orca].each do |name|
  found = ENV.fetch('PATH', '').split(File::PATH_SEPARATOR).any? { |dir| File.executable?(File.join(dir, name)) }
  puts "#{name}: #{found ? 'available' : 'missing'}"
end
