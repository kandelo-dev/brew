# typed: true
# frozen_string_literal: true

require "formula"
require "test/support/fixtures/testball"

RSpec.describe Formula do
  # The extension prepends itself to Formula, which would change every other
  # spec's formulae, so extend only this one.
  subject(:testball) do
    allow(described_class).to receive(:prepend)
    require "extend/os/kandelo/formula"
    Testball.new.extend(OS::Kandelo::Formula)
  end

  describe "#shared_library" do
    test_each([
      [["foobar"], "foobar.so"],
      [["foobar", 2], "foobar.so.2"],
      [["foobar", nil], "foobar.so"],
      [["foobar", "*"], "foobar.so{,.*}"],
      [["*"], "*.so{,.*}"],
      [["*", 2], "*.so.2"],
      [["*", nil], "*.so{,.*}"],
      [["*", "*"], "*.so{,.*}"],
    ]) do |(args, expected)|
      it "generates a shared library name for #{args.inspect}" do
        expect(testball.shared_library(*args)).to eq(expected)
      end
    end
  end

  it "makes run paths relative to the program's directory" do
    expect(testball.rpath).to eq("$ORIGIN/../lib")
  end
end
