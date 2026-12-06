# typed: strict
# frozen_string_literal: true

require "utils/brew_command"

require "diagnostic"
require "formula"
require "json"
require "tap"

module Homebrew
  module DevCmd
    class Lgtm < AbstractCommand
      include SystemCommand::Mixin

      # Enough to show an agent what failed without flooding its context.
      MAX_STOP_HOOK_REASON_LINES = 100

      cmd_args do
        description <<~EOS
          Run `brew typecheck`, `brew style --changed` and the relevant `brew tests`,
          `brew audit` and `brew test` checks in one go.
        EOS
        switch "--online",
               description: "Run additional, slower checks that require a network connection."
        switch "--stop-hook",
               description: "Run as the `Stop` hook of an AI agent such as Claude Code, Codex or Cursor: " \
                            "when the checks fail, tell the agent once to fix them rather than stop."
        named_args :none
      end

      sig { override.void }
      def run
        if args.stop_hook?
          result = system_command HOMEBREW_BREW_FILE,
                                  args:         ["lgtm", *("--online" if args.online?)],
                                  print_stderr: false
          return if result.success?

          # Agents pass the hook's JSON input on stdin; a terminal has none to wait for.
          hook_input = JSON.parse(($stdin.read unless $stdin.tty?).presence || "{}")
          # Only tell the agent once per turn so failures it cannot fix do not loop forever: Claude Code
          # and Codex set `stop_hook_active` and Cursor `loop_count` once it has been told to continue.
          if hook_input["stop_hook_active"] || hook_input["loop_count"].to_i.positive?
            $stderr.print result.merged_output
            Homebrew.failed = true
          else
            output_end = result.merged_output.lines.last(MAX_STOP_HOOK_REASON_LINES).join
            puts JSON.generate(
              decision: "block",
              reason:   "`brew lgtm` failed. Fix the failures and rerun it until it passes before stopping.\n\n" \
                        "#{output_end}",
            )
          end
          return
        end

        Utils::GemSetup.install_bundler_gems!(groups: Utils::GemSetup.valid_gem_groups - ["sorbet"])

        tap = Tap.from_path(Dir.pwd)

        checks = Diagnostic::Checks.new
        git_origin = if tap.nil?
          checks.check_brew_git_origin
        elsif tap.core_tap?
          checks.examine_git_origin(tap.git_repository, Homebrew::EnvConfig.core_git_remote)
        elsif tap.official?
          checks.examine_git_origin(tap.git_repository, tap.default_remote)
        end
        opoo git_origin.to_s if git_origin

        typecheck_args = ["typecheck", tap&.name].compact
        ohai "brew #{typecheck_args.join(" ")}"
        Utils::BrewCommand.run!(*typecheck_args)
        puts

        ohai "brew style --changed --fix"
        Utils::BrewCommand.run! "style", "--changed", "--fix"
        puts

        if tap
          added_files = Utils.popen_read("git", "diff", "--name-only", "--no-relative", "--diff-filter=A", "main")
                             .split("\n")
          changed_formulae = []
          new_formulae = []
          changed_casks = []
          new_casks = []
          changed_audit_args = ["--strict"]
          changed_audit_args << "--online" if args.online?
          new_audit_args = args.online? ? ["--new"] : ["--strict"]

          Utils.popen_read("git", "diff", "--name-only", "--no-relative", "--diff-filter=AMR", "main")
               .split("\n")
               .each do |file|
            next if file.blank?

            tapped_name = "#{tap.name}/#{File.basename(file, ".rb")}"

            if tap.formula_file?(file)
              (added_files.include?(file) ? new_formulae : changed_formulae) << tapped_name
            elsif tap.cask_file?(file)
              (added_files.include?(file) ? new_casks : changed_casks) << tapped_name
            end
          end

          if Utils.popen_read("git", "ls-files", "--others", "--exclude-standard", "--full-name")
                  .split("\n")
                  .any? { |file| tap.formula_file?(file) || tap.cask_file?(file) }
            opoo "Untracked formula or cask files are not checked by `brew lgtm`; stage or commit them first."
          end

          if !args.online? && [*new_formulae, *new_casks].present?
            opoo "New formulae or casks were detected. Run `brew lgtm --online` to include `brew audit --new` checks."
          end

          unless changed_formulae.empty?
            ohai "brew audit #{changed_audit_args.join(" ")} --skip-style --formula #{changed_formulae.join(" ")}"
            Utils::BrewCommand.run! "audit", *changed_audit_args, "--skip-style", "--formula",
                                    *changed_formulae
            puts
          end

          unless new_formulae.empty?
            ohai "brew audit #{new_audit_args.join(" ")} --skip-style --formula #{new_formulae.join(" ")}"
            Utils::BrewCommand.run! "audit", *new_audit_args, "--skip-style", "--formula",
                                    *new_formulae
            puts
          end

          unless changed_casks.empty?
            ohai "brew audit #{changed_audit_args.join(" ")} --skip-style --cask #{changed_casks.join(" ")}"
            Utils::BrewCommand.run! "audit", *changed_audit_args, "--skip-style", "--cask",
                                    *changed_casks
            puts
          end

          unless new_casks.empty?
            ohai "brew audit #{new_audit_args.join(" ")} --skip-style --cask #{new_casks.join(" ")}"
            Utils::BrewCommand.run! "audit", *new_audit_args, "--skip-style", "--cask", *new_casks
            puts
          end

          formulae_to_test = [*changed_formulae, *new_formulae].select do |formula_name|
            next true if Formulary.factory(formula_name).latest_version_installed?

            opoo "Skipping `brew test #{formula_name}`; the latest version is not installed."
            false
          end
          return if formulae_to_test.empty?

          ohai "brew test #{formulae_to_test.join(" ")}"
          Utils::BrewCommand.run! "test", *formulae_to_test
        else
          audit_or_tests_args = ["--changed"]
          audit_or_tests_args << "--online" if args.online?
          ohai "brew tests #{audit_or_tests_args.join(" ")}"
          Utils::BrewCommand.run! "tests", *audit_or_tests_args
        end
      end
    end
  end
end
