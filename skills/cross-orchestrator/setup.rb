require 'fileutils'
require 'yaml'

source = File.join(__dir__, 'defaults', 'agents')
target = File.expand_path('~/.agents/cross-orchestrator-repo/agents')
routing = YAML.safe_load(File.read(File.join(source, 'routing.yaml')))
roles = routing.fetch('roles')
abort 'No roles in bundled routing' unless roles.is_a?(Hash) && !roles.empty?
files = ['routing.yaml']
roles.each do |name, route|
  abort "Invalid role #{name}" unless name.match?(/\A[a-z-]+\z/) && route.fetch('prompt_file') == "./#{name}.md"
  files << "#{name}.md"
end
files.each { |file| abort "Missing bundled file #{file}" unless File.file?(File.join(source, file)) }
FileUtils.mkdir_p(target)
files.each do |file|
  dest = File.join(target, file)
  if File.exist?(dest) || File.symlink?(dest)
    puts "Preserved #{dest}"
  else
    FileUtils.cp(File.join(source, file), dest)
    puts "Installed #{dest}"
  end
end
puts 'Review ~/.agents/cross-orchestrator-repo/agents/routing.yaml and configure provider credentials on this device.'
