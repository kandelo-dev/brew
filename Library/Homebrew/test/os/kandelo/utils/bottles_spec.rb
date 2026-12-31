# typed: true
# frozen_string_literal: true

require "utils/bottles"

RSpec.describe Utils::Bottles do
  # The extension prepends itself to Utils::Bottles, which would change every
  # other spec's bottles, so extend only these.
  before do
    allow(described_class.singleton_class).to receive(:prepend)
    allow(described_class::Collector).to receive(:prepend)
    require "extend/os/kandelo/utils/bottles"
    allow(OS).to receive(:kernel_version).and_return(Version.new("56.178-8054aced"))
  end

  let(:collector) { described_class::Collector.new.extend(OS::Kandelo::Bottles::Collector) }

  def tag(symbol) = described_class::Tag.from_symbol(symbol)

  def add(symbol) = collector.add(tag(symbol), checksum: Checksum.new("a" * 64), cellar: :any)

  describe ".tag" do
    subject(:bottles) { Module.new { def self.tag(tag = nil) = Utils::Bottles.tag(tag) } }

    before do
      bottles.singleton_class.prepend(OS::Kandelo::Bottles::ClassMethods)
      allow(Hardware::CPU).to receive(:arch).and_return(:wasm32)
    end

    it "names the program ABI of the running Kandelo, unless given a tag", :aggregate_failures do
      expect(bottles.tag.to_sym).to eq(:wasm32_kandelo56)
      expect(bottles.tag(:wasm32_kandelo57).to_sym).to eq(:wasm32_kandelo57)
    end
  end

  describe "Collector#find_matching_tag" do
    it "finds only the bottle for the same program ABI", :aggregate_failures do
      add(:wasm32_kandelo56)
      add(:wasm32_kandelo57)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo56))).to eq(:wasm32_kandelo56)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo57))).to eq(:wasm32_kandelo57)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo58))).to be_nil
    end

    it "takes a bottle that names no program ABI as one for 56", :aggregate_failures do
      add(:wasm32_kandelo)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo56), no_older_versions: true)).to eq(:wasm32_kandelo)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo57))).to be_nil
    end

    it "prefers the bottle that names the program ABI" do
      add(:wasm32_kandelo)
      add(:wasm32_kandelo56)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo56))).to eq(:wasm32_kandelo56)
    end

    it "finds a bottle for every system" do
      add(:all)
      expect(collector.find_matching_tag(tag(:wasm32_kandelo57))).to eq(:all)
    end
  end
end
