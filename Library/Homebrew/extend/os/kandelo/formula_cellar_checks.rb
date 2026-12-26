# typed: strict
# frozen_string_literal: true

module OS
  module Kandelo
    module FormulaCellarChecks
      extend T::Helpers

      requires_ancestor { ::FormulaCellarChecks }

      # Kandelo names versioned shared libraries `libfoo.so.1`, as Linux does.
      sig { params(filename: ::Pathname).returns(T::Boolean) }
      def valid_library_extension?(filename)
        super || filename.basename.to_s.include?(".so.")
      end
    end
  end
end

FormulaCellarChecks.prepend(OS::Kandelo::FormulaCellarChecks)
