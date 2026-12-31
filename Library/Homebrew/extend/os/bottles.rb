# typed: strict
# frozen_string_literal: true

require "extend/os/mac/utils/bottles" if OS.mac?
require "extend/os/kandelo/utils/bottles" if RbConfig::CONFIG["host_os"].include?("kandelo")
