# typed: strict
# frozen_string_literal: true

if OS.mac?
  require "extend/os/mac/formula"
elsif OS.linux?
  require "extend/os/linux/formula"
end
require "extend/os/kandelo/formula" if RbConfig::CONFIG["host_os"].include?("kandelo")
