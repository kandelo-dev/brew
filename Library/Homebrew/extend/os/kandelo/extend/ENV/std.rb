# typed: strict
# frozen_string_literal: true

module OS
  module Kandelo
    module Stdenv
      extend T::Helpers

      requires_ancestor { ::SharedEnvExtension }

      sig {
        params(
          formula:         T.nilable(::Formula),
          cc:              T.nilable(String),
          build_bottle:    T.nilable(T::Boolean),
          bottle_arch:     T.nilable(String),
          testing_formula: T::Boolean,
          debug_symbols:   T.nilable(T::Boolean),
        ).void
      }
      def setup_build_environment(formula: nil, cc: nil, build_bottle: false, bottle_arch: nil,
                                  testing_formula: false, debug_symbols: false)
        super

        # As on Linux, so that a formula's test finds the shared libraries of
        # a keg-only formula. The compiler searches the prefix by itself.
        prepend_path "LD_RUN_PATH", HOMEBREW_PREFIX/"lib"
        prepend_path "LD_RUN_PATH", formula.lib if formula
      end
    end
  end
end

Stdenv.prepend(OS::Kandelo::Stdenv)
