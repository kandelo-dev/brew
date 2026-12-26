# typed: strict
# frozen_string_literal: true

require "os/kandelo/wasm"

# Kandelo: programs and libraries are WebAssembly modules, so `brew linkage`
# reads what they link against from those.
module WasmPathname
  module ClassMethods
    sig { params(path: T.any(Pathname, String, WasmShim)).returns(WasmShim) }
    def wrap(path)
      return path if path.is_a?(WasmShim)

      path = ::Pathname.new(path)
      path.extend(WasmShim)
      T.cast(path, WasmShim)
    end
  end
end

BinaryPathname.singleton_class.prepend(WasmPathname::ClassMethods)
require "extend/os/kandelo/extend/pathname/os"

Pathname.singleton_class.prepend(OS::Kandelo::Pathname::ClassMethods)
