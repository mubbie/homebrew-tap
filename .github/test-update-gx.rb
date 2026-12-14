# frozen_string_literal: true

require "tmpdir"
require "rbconfig"

script = File.expand_path("update-gx.rb", __dir__)
formula = File.read(File.expand_path("../gx-git.rb", __dir__))
current = formula[/^  version "([^"]+)"$/, 1]
version = "#{current.split('.').first.to_i + 1}.0.0"
Dir.mktmpdir do |dir|
  Dir.chdir(dir) do
    File.write("gx-git.rb", formula)
    lines = %w[darwin_amd64 darwin_arm64 linux_amd64 linux_arm64].each_with_index.map do |platform, index|
      "#{index.to_s * 64}  gx_#{version}_#{platform}.tar.gz"
    end
    [lines.drop(1), lines + [lines.first], ["bad"] + lines.drop(1)].each do |invalid|
      File.write("checksums", invalid.join("\n"))
      abort "Accepted bad checksums" if system(RbConfig.ruby, script, version, "checksums", err: File::NULL)
      abort "Partial update" unless File.read("gx-git.rb") == formula
    end
    File.write("checksums", lines.join("\n"))
    2.times { system(RbConfig.ruby, script, version, "checksums", exception: true) }
    updated = File.read("gx-git.rb")
    lines.each do |line|
      checksum, filename = line.split
      abort "Incorrect update" unless updated.include?(filename) && updated.include?(checksum)
    end
    system(RbConfig.ruby, "-c", "gx-git.rb", exception: true)
  end
end
