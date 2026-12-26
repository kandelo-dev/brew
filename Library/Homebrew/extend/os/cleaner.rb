# typed: strict
# frozen_string_literal: true

if OS.mac?
  require "extend/os/mac/cleaner"
elsif OS.linux?
  require "extend/os/linux/cleaner"
end
require "extend/os/kandelo/cleaner" if RbConfig::CONFIG["host_os"].include?("kandelo")
