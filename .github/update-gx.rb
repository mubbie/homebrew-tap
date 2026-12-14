# frozen_string_literal: true

require "rubygems"

version, manifest = ARGV
abort "Expected a stable release version" unless /\A\d+\.\d+\.\d+\z/.match?(version)

path = "gx-git.rb"
formula = File.read(path)
current = formula[/^  version "([^"]+)"$/, 1]
abort "Missing formula version" unless current
abort "Refusing to downgrade gx" if Gem::Version.new(version) < Gem::Version.new(current)

# Preserve the install methods and tests emitted by GoReleaser.
lines = File.readlines(manifest, chomp: true)
formula.sub!(%Q(  version "#{current}"), %Q(  version "#{version}"))
%w[darwin_amd64 darwin_arm64 linux_amd64 linux_arm64].each do |platform|
  name = "gx_#{version}_#{platform}.tar.gz"
  matches = lines.filter_map { |line| line[/\A([0-9a-f]{64})\s+#{Regexp.escape(name)}\z/, 1] }
  abort "Expected one checksum for #{name}" unless matches.size == 1

  prefix = "https://github.com/mubbie/gx-cli/releases/download"
  old = "#{prefix}/v#{current}/gx_#{current}_#{platform}.tar.gz"
  pattern = /#{Regexp.escape(old)}("\s+sha256 ")[0-9a-f]{64}"/
  abort "Unexpected formula entry for #{platform}" unless formula.scan(pattern).size == 1
  formula.sub!(pattern) { "#{prefix}/v#{version}/#{name}#{Regexp.last_match(1)}#{matches.first}\"" }
end
File.write(path, formula)
