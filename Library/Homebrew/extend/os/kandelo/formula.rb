# typed: strict
# frozen_string_literal: true

module OS
  module Kandelo
    module Formula
      extend T::Helpers

      requires_ancestor { ::Formula }

      # Kandelo names shared libraries `libfoo.so.1`, as Linux does.
      sig { params(name: String, version: T.nilable(T.any(String, Integer))).returns(String) }
      def shared_library(name, version = nil)
        suffix = if version == "*" || (name == "*" && version.blank?)
          "{,.*}"
        elsif version.present?
          ".#{version}"
        end
        "#{name}.so#{suffix}"
      end

      # Kandelo's loader reads `$ORIGIN` in a run path, as ELF loaders do.
      sig { returns(String) }
      def loader_path
        "$ORIGIN"
      end
    end
  end
end

Formula.prepend(OS::Kandelo::Formula)
