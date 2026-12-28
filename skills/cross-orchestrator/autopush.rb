require 'fileutils'
require 'yaml'
require 'tmpdir'
require 'digest'
require 'open3'
root = File.expand_path('~/.agents')
repo = File.join(root, 'cross-orchestrator-repo')
skill = File.join(root, 'skills/cross-orchestrator')
abort 'Missing repository' unless File.directory?(File.join(repo, '.git'))
File.open(File.join(repo, '.sync-lock'), 'w') do |lock|
  exit unless lock.flock(File::LOCK_EX | File::LOCK_NB)
  files = Dir.glob(File.join(skill, '**/*.{md,rb,yaml,yml}')) + Dir.glob(File.join(repo, 'agents/*.md'))
  digest = Digest::SHA256.new
  files.sort.each { |file| digest << file << Digest::SHA256.file(file).hexdigest if File.file?(file) && !File.symlink?(file) }
  fingerprint = digest.hexdigest
  marker = File.join(repo, '.sync-fingerprint')
  exit if File.file?(marker) && File.read(marker) == fingerprint
  Dir.chdir(repo) do
    abort 'Fetch failed' unless system('git', 'fetch', '--tags', 'origin', 'main')
    abort 'Remote changed, manual reconciliation required' unless `git rev-parse HEAD`.strip == `git rev-parse origin/main`.strip
    status_output, status = Open3.capture2('git', 'status', '--porcelain', '--untracked-files=no', '--', '.', ':(exclude)**/routing.yaml')
    abort 'Cannot inspect worktree' unless status.success?
    abort 'Worktree has unrelated local changes' unless status_output.strip.empty?
    abort 'Index contains staged changes' unless system('git', 'diff', '--cached', '--quiet')
    system('ruby', File.join(skill, 'package.rb')) or abort 'Package failed'
    Dir.mktmpdir do |dir|
      system('unzip', '-q', File.join(skill, 'cross-orchestrator.zip'), '-d', dir) or abort 'Extract failed'
      snapshot = File.join(dir, 'cross-orchestrator')
      FileUtils.rm_rf('skills/cross-orchestrator')
      FileUtils.cp_r(File.join(snapshot, 'skills/cross-orchestrator'), 'skills/')
      Dir.glob(File.join(snapshot, 'agents/*.md')).each { |file| FileUtils.cp(file, 'agents/') }
      %w[INSTALL.md install.rb].each { |entry| FileUtils.cp(File.join(snapshot, entry), entry) }
    end
    system('git', 'add', '-A', '--', 'agents/*.md', 'skills', 'INSTALL.md', 'install.rb', ':(exclude)**/routing.yaml') or abort 'Stage failed'
    staged, status = Open3.capture2('git', 'diff', '--cached', '--name-only', '-z')
    abort 'Cannot inspect staged files' unless status.success?
    abort 'Routing file staged' if staged.split("\0").any? { |name| File.basename(name) == 'routing.yaml' }
    if system('git', 'diff', '--cached', '--quiet')
      File.write(marker, fingerprint)
      exit
    end
    tags = `git tag --list 'v0.1.*'`.lines.map { |tag| tag.strip[/\Av0\.1\.(\d+)\z/, 1] }.compact.map(&:to_i)
    version = "v0.1.#{(tags.max || 0) + 1}"
    system('git', '-c', 'user.name=ifanferdi', '-c', 'user.email=ifanferdi@users.noreply.github.com', 'commit', '-m', "Update cross-orchestrator #{version}") or abort 'Commit failed'
    system('git', 'tag', version) or abort 'Tag failed'
    system('git', 'push', '--atomic', 'origin', 'HEAD:main', "refs/tags/#{version}") or abort 'Push failed; local commit retained for manual recovery'
    File.write(marker, fingerprint)
  end
end
