# typed: true
# frozen_string_literal: true

require "formula_cellar_checks"
require "extend/os/kandelo/formula_cellar_checks"

RSpec.describe OS::Kandelo::FormulaCellarChecks do
  subject(:checks) do
    Class.new do
      include FormulaCellarChecks
    end.new
  end

  it "accepts versioned shared libraries", :aggregate_failures do
    expect(checks.valid_library_extension?(Pathname("lib/libfoo.so.1.2"))).to be true
    expect(checks.valid_library_extension?(Pathname("lib/libfoo.so"))).to be true
    expect(checks.valid_library_extension?(Pathname("lib/libfoo.txt"))).to be false
  end
end
