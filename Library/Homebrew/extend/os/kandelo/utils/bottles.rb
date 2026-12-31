# typed: strict
# frozen_string_literal: true

module OS
  module Kandelo
    # Kandelo: a program runs only on a Kandelo of the program ABI it was built
    # for, so a bottle's tag names that ABI, as macOS tags name the macOS
    # version: `wasm32_kandelo56`. A formula can list a bottle for each ABI.
    module Bottles
      # The system of a bottle for a program ABI, by default the running
      # Kandelo's: `uname -r` starts with it.
      sig { params(abi: String).returns(Symbol) }
      def self.system(abi = ::OS.kernel_version.major.to_s) = :"kandelo#{abi}"

      module ClassMethods
        sig { params(tag: T.nilable(T.any(Symbol, Utils::Bottles::Tag))).returns(Utils::Bottles::Tag) }
        def tag(tag = nil)
          return super unless tag.nil?

          Utils::Bottles::Tag.new(system: OS::Kandelo::Bottles.system, arch: ::Hardware::CPU.arch)
        end
      end

      module Collector
        extend T::Helpers

        requires_ancestor { Utils::Bottles::Collector }

        # KANDELO-REVISIT: drop this once no formula lists a `wasm32_kandelo`
        # bottle. Bottles got that tag before tags named an ABI, and all of
        # them are for program ABI 56.
        sig {
          params(tag:               Utils::Bottles::Tag,
                 no_older_versions: T::Boolean).returns(T.nilable(Utils::Bottles::Tag))
        }
        def find_matching_tag(tag, no_older_versions: false)
          matching_tag = super
          return matching_tag if matching_tag || tag.system != OS::Kandelo::Bottles.system("56")

          super(Utils::Bottles::Tag.new(system: :kandelo, arch: tag.arch), no_older_versions:)
        end
      end
    end
  end
end

Utils::Bottles.singleton_class.prepend(OS::Kandelo::Bottles::ClassMethods)
Utils::Bottles::Collector.prepend(OS::Kandelo::Bottles::Collector)
