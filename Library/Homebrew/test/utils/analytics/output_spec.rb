# typed: false
# frozen_string_literal: true

require "api"
require "cmd/info"
require "utils/analytics"
require "utils/analytics/output"

RSpec.describe Utils::Analytics do
  let(:args) { Homebrew::Cmd::Info.new(["foo"]).args }
  let(:failed_download) { ErrorDuringExecution.new(["curl"], status: 22) }

  before do
    allow(Homebrew::EnvConfig).to receive_messages(no_analytics?: false, no_github_api?: false)
  end

  describe "::formula_output" do
    it "prints nothing when the formula names can't be downloaded" do
      allow(Homebrew::API).to receive(:formula_name?).and_raise(failed_download)

      expect { described_class.formula_output(formula("foo") { url "foo-1.0" }, args:) }
        .not_to output.to_stdout
    end
  end

  describe "::cask_output" do
    it "prints nothing when the cask names can't be downloaded" do
      allow(Homebrew::API).to receive(:cask_token?).and_raise(failed_download)

      expect { described_class.cask_output(Cask::Cask.new("foo"), args:) }.not_to output.to_stdout
    end
  end
end
