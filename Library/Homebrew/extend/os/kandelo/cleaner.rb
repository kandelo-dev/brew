# typed: strict
# frozen_string_literal: true

require "os/kandelo/wasm"

module OS
  module Kandelo
    module Cleaner
      private

      # Programs become executable whatever mode they were installed with, as on
      # macOS and Linux. `install -o root` leaves mode 0600 behind when it isn't
      # run as root.
      sig { params(path: ::Pathname).returns(T::Boolean) }
      def executable_path?(path)
        return true if super

        file = ::Pathname.new(path)
        file.extend(WasmShim)
        T.cast(file, WasmShim).binary_executable?
      end
    end
  end
end

Cleaner.prepend(OS::Kandelo::Cleaner)
