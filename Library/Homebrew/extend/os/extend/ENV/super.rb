# typed: strict
# frozen_string_literal: true

if OS.mac?
  require "extend/os/mac/extend/ENV/super"
elsif OS.linux?
  require "extend/os/linux/extend/ENV/super"
end
require "extend/os/kandelo/extend/ENV/super" if RbConfig::CONFIG["host_os"].include?("kandelo")
