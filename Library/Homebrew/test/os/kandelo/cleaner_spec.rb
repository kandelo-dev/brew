# typed: true
# frozen_string_literal: true

require "cleaner"
require "formula"
require "extend/os/kandelo/cleaner"

RSpec.describe OS::Kandelo::Cleaner do
  let(:f) { formula("cleaner_test", url: "foo-1.0") }

  # A module with an empty type section, after `sections`.
  def install(path, *sections)
    path.dirname.mkpath
    path.binwrite("\0asm\1\0\0\0".b + sections.join + "\1\1\0".b)
    path.chmod 0600
  end

  it "makes programs executable, but not libraries" do
    install f.bin/"foo"
    install f.lib/"libfoo.so", "\0\x0f\x08dylink.0\1\4\0\0\0\0".b
    Cleaner.new(f).clean
    expect([f.bin/"foo", f.lib/"libfoo.so"].map { |path| path.stat.mode }).to eq([0100555, 0100444])
  end
end
