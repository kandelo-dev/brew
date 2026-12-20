# typed: true
# frozen_string_literal: true

require "test_bot"

RSpec.describe Homebrew::TestBot::Step do
  subject(:step) { described_class.new(command, env:, verbose:) }

  let(:command) { ["brew", "config"] }
  let(:env) { {} }
  let(:verbose) { false }

  def run_with_output(*lines, success: true)
    allow(step).to receive(:system_command) do |*, &block|
      lines.each { |line| block.call(:stdout, line) }
      instance_double(SystemCommand::Result, success?: success)
    end
    step.run
  end

  describe "#run" do
    test_each([RuntimeError.new("cask installation failed"), SystemExit.new(1)]) do |error|
      it "records an in-process #{error.class} before exiting with --fail-fast" do
        expect { step.run(fail_fast: true) { raise error } }
          .to raise_error(SystemExit).and change { [step.status, step.output] }.to([:failed, error.message])
      end
    end

    it "runs the command" do
      expect(step).to receive(:system_command)
        .with("brew", args: ["config"], env:, print_stderr: verbose, print_stdout: verbose)
        .and_return(instance_double(SystemCommand::Result, success?: true))
      step.run
    end

    it "records the command's output" do
      run_with_output("built\n", "installed\n")
      expect(step.output).to eq("built\ninstalled\n")
    end

    it "records no output when the command prints nothing" do
      run_with_output
      expect(step.output).to be_nil
    end

    it "replaces invalid UTF-8 in the output" do
      run_with_output("caf\xC3\n".b)
      expect(step.output).to eq("caf�\n")
    end

    it "prints the full output when the command fails" do
      expect { run_with_output("first\n", "last\n", success: false) }
        .to output(/^first\nlast\n/).to_stdout
    end
  end

  describe "#truncate_output" do
    it "returns the output from shortly before the first error" do
      run_with_output(*(1..8).map { |i| "line #{i}\n" }, "Error: failed\n", "after\n")
      expect(step.truncate_output(max_kb: 4, context_lines: 2)).to eq("line 7\nline 8\nError: failed\nafter\n")
    end

    it "returns the end of the output when there is no error" do
      run_with_output("first\n", "ab\n", "c\n")
      expect(step.truncate_output(max_kb: 5, context_lines: 2)).to eq("ab\nc\n")
    end
  end
end
