# typed: strict
# frozen_string_literal: true

# Kandelo: Homebrew runs Kandelo as neither macOS nor Linux, and test-bot
# implements these only in its macOS and Linux extensions.
module OS
  module Kandelo
    module TestBot
      module ClassMethods
        extend T::Helpers

        requires_ancestor { T.class_of(::Homebrew::TestBot) }

        sig { returns(String) }
        def runner_os_title
          OS.kernel_name
        end

        sig { returns(String) }
        def runner_os_title_with_arch
          "#{runner_os_title} #{::Hardware::CPU.arch}"
        end
      end

      module TestFormulae
        extend T::Helpers

        requires_ancestor { ::Homebrew::TestBot::TestFormulae }

        # A Kandelo job runs in a container on an Ubuntu runner, so its
        # artifacts are named after the runner, as in bottles_ubuntu-latest.
        sig { returns(String) }
        def previous_run_artifact_specifier
          "{kandelo,ubuntu}"
        end
      end
    end
  end
end

Homebrew::TestBot.singleton_class.prepend(OS::Kandelo::TestBot::ClassMethods)
Homebrew::TestBot::TestFormulae.prepend(OS::Kandelo::TestBot::TestFormulae)
