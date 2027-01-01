# typed: true
# frozen_string_literal: true

require "extend/ENV"
require "extend/os/kandelo/extend/ENV/super"

RSpec.describe OS::Kandelo::Superenv do
  it "records run paths for a formula and its dependencies" do
    env = T.let({}, T.untyped).extend(EnvActivation).extend(Superenv)
    (HOMEBREW_PREFIX/"opt/dependency/lib").mkpath
    env.run_time_deps = [formula("dependency", url: "dependency-1.0")]
    env.setup_build_environment(formula: formula("testball", url: "testball-1.0"))
    expect(env["HOMEBREW_RPATH_PATHS"]).to match(%r{\A[^:]+/testball/1\.0/lib:[^:]+/opt/dependency/lib:[^:]+/lib\z})
  end

  it "has Go run its tools through the program that asks the host" do
    env = T.let({}, T.untyped).extend(EnvActivation).extend(Superenv)
    allow(File).to receive(:executable?).and_call_original
    { false => nil, true => "-toolexec=/usr/bin/kandelo-go-tool" }.each do |available, flags|
      allow(File).to receive(:executable?).with("/usr/bin/kandelo-go-tool").and_return(available)
      env.setup_build_environment(formula: formula("testball", url: "testball-1.0"))
      expect(env["GOFLAGS"]).to eq(flags)
    end
  end

  it "finds the pkg-config files of the C library's libraries" do
    env = T.let({}, T.untyped).extend(EnvActivation).extend(Superenv)
    expect(env.homebrew_extra_pkg_config_paths).to eq([Pathname("/usr/lib/pkgconfig")])
  end
end
