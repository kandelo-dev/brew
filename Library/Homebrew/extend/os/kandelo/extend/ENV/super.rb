# typed: strict
# frozen_string_literal: true

module OS
  module Kandelo
    module Superenv
      extend T::Helpers

      requires_ancestor { SharedEnvExtension }
      requires_ancestor { ::Superenv }

      sig {
        params(
          formula:         T.nilable(Formula),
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

        self["HOMEBREW_RPATH_PATHS"] = determine_rpath_paths(formula).to_s
      end

      # The files of the libraries that Kandelo's C library brings, libdrm and
      # gbm, as macOS has those of its own.
      sig { returns(T::Array[::Pathname]) }
      def homebrew_extra_pkg_config_paths
        [::Pathname.new("/usr/lib/pkgconfig")]
      end

      # Where a program finds its shared libraries, as on Linux, so that it
      # also finds those of keg-only dependencies.
      sig { params(formula: T.nilable(Formula)).returns(PATH) }
      def determine_rpath_paths(formula)
        PATH.new(
          *formula&.lib,
          PATH.new(run_time_deps.map { |dep| dep.opt_lib.to_s }).existing,
          "#{HOMEBREW_PREFIX}/lib",
        )
      end
    end
  end
end

Superenv.prepend(OS::Kandelo::Superenv)
