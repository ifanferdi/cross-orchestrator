require 'yaml'
require 'tmpdir'
require 'fileutils'
require 'cgi'
require 'digest'

label = 'local.cross-orchestrator.zip'
plist = File.expand_path("~/Library/LaunchAgents/#{label}.plist")
domain = "gui/#{Process.uid}"
log = File.expand_path('~/Library/Logs/cross-orchestrator-zip.log')
abort 'Usage: ruby package.rb [--enable | --disable]' unless [[], ['--enable'], ['--disable']].include?(ARGV)
if ARGV.any?
  abort 'Automatic mode requires macOS' unless RUBY_PLATFORM.include?('darwin')
  if system('launchctl', 'print', "#{domain}/#{label}", out: File::NULL, err: File::NULL)
    abort 'Cannot unload job' unless system('launchctl', 'bootout', "#{domain}/#{label}")
  end
  if ARGV.first == '--disable'
    FileUtils.rm_f(plist)
    exit
  end
  FileUtils.mkdir_p(File.dirname(plist))
  FileUtils.mkdir_p(File.dirname(log))
  File.write(plist, <<~XML)
    <?xml version="1.0" encoding="UTF-8"?>
    <plist version="1.0"><dict>
      <key>Label</key><string>#{label}</string>
      <key>ProgramArguments</key><array><string>#{CGI.escapeHTML(RbConfig.ruby)}</string><string>#{CGI.escapeHTML(File.expand_path(__FILE__))}</string></array>
      <key>RunAtLoad</key><true/>
      <key>StartInterval</key><integer>30</integer>
      <key>StandardErrorPath</key><string>#{CGI.escapeHTML(log)}</string>
    </dict></plist>
  XML
  abort 'Cannot load job' unless system('launchctl', 'bootstrap', domain, plist)
  exit
end

name = 'cross-orchestrator'
dest = File.join(__dir__, "#{name}.zip")
agents = File.expand_path('../../cross-orchestrator-repo/agents', __dir__)
File.open(__FILE__, 'r') do |lock|
  lock.flock(File::LOCK_EX)
  cache = File.join(__dir__, '.zip-fingerprint')
  inputs = Dir.glob(File.join(__dir__, '**/*.{md,rb,py,yaml,yml}')) +
           Dir.glob(File.join(agents, '*.{md,yaml}'))
  digest = Digest::SHA256.new
  inputs.sort.each do |path|
    next if File.symlink?(path) || !File.file?(path)
    digest << path << Digest::SHA256.file(path).hexdigest
  end
  fingerprint = digest.hexdigest
  if File.file?(dest) && File.file?(cache) && File.read(cache) == fingerprint + Digest::SHA256.file(dest).hexdigest
    exit
  end
  Dir.mktmpdir('pack-', File.dirname(__dir__)) do |tmp|
    root = File.join(tmp, name)
    copy = lambda do |src, path|
      abort "Invalid source: #{src}" unless File.file?(src) && !File.symlink?(src) && File.size?(src)
      target = File.join(root, path)
      FileUtils.mkdir_p(File.dirname(target))
      FileUtils.cp(src, target)
      File.utime(946684800, 946684800, target)
    end
    copy.call(File.join(agents,'routing.yaml'), 'agents/routing.yaml')
    roles = YAML.safe_load(File.read(File.join(root,'agents/routing.yaml'))).fetch('roles')
    abort 'Missing roles' unless roles.is_a?(Hash) && !roles.empty?
    roles.each do |role, route|
      abort "Invalid route: #{role}" unless role.match?(/\A[a-z-]+\z/) && route['prompt_file'] == "./#{role}.md"
      copy.call(File.join(agents, "#{role}.md"), "agents/#{role}.md")
    end
    Dir.chdir(__dir__) do
      files = Dir.glob('**/*.{md,rb,py,yaml,yml}').reject { |f| File.symlink?(f) || !File.file?(f) }
      required = %w[SKILL.md INSTALL.md DISPATCH.md EVIDENCE.md ORCA.md SMOKE-TEST.md dispatch.rb idle.rb usage.rb install.rb package.rb]
      abort "Missing: #{required - files}" unless (required - files).empty?
      files.each { |file| copy.call(file, "skills/#{name}/#{file}") }
    end
    %w[INSTALL.md install.rb].each do |file|
      FileUtils.cp(File.join(root,"skills/#{name}/#{file}"),File.join(root,file), preserve: true)
    end
    archive = File.join(tmp,'output.zip')
    Dir.chdir(tmp) do
      files = Dir.glob("#{name}/**/*").select { |f| File.file?(f) }.sort
      abort 'ZIP failed' unless system('zip','-Xq',archive,*files)
      abort 'Invalid ZIP' unless system('unzip','-tqq',archive)
    end
    unless File.file?(dest) && FileUtils.compare_file(archive,dest)
      File.rename(archive,dest)
      puts "Updated #{dest}"
    end
    stamp = File.join(tmp, 'stamp')
    File.write(stamp, fingerprint + Digest::SHA256.file(dest).hexdigest)
    File.rename(stamp, cache)
  end
end
