# typed: true
# frozen_string_literal: true

require "extend/ENV"
require "extend/os/kandelo/extend/ENV/std"

RSpec.describe OS::Kandelo::Stdenv do
  it "records run paths for a formula and the prefix" do
    env = T.let({}, T.untyped).extend(EnvActivation).extend(Stdenv)
    env.setup_build_environment(formula: formula("testball", url: "testball-1.0"))
    expect(env["LD_RUN_PATH"]).to match(%r{\A[^:]+/testball/1\.0/lib:[^:]+/lib\z})
  end
end
