# typed: true
# frozen_string_literal: true

require "os/kandelo/wasm"

RSpec.describe WasmShim do
  let(:dir) { mktmpdir }

  # A LEB128 number, always in two bytes.
  def number(value) = [(value & 0x7f) | 0x80, value >> 7].pack("C2")

  def string(value) = number(value.bytesize) + value.b

  def section(id, data) = [id].pack("C") + number(data.bytesize) + data

  def strings(kind, values) = section(kind, number(values.length) + values.map { |value| string(value) }.join)

  def write(name, *sections)
    path = dir/name
    path.dirname.mkpath
    path.binwrite("\0asm\1\0\0\0".b + sections.join)
    path.extend(described_class)
  end

  def library(name, needed: [], rpaths: [])
    memory = section(1, [0, 0, 0, 0].pack("C*"))
    write(name, section(0, string("dylink.0") + memory + strings(2, needed) + strings(5, rpaths)))
  end

  # The type and data sections of a program, with the segment that names its
  # libraries after other data.
  def program(name, needed: [], rpath: "")
    texts = [*needed, rpath]
    offsets = texts.each_index.map do |index|
      24 + (4 * needed.length) + texts.first(index).sum { |text| text.bytesize + 1 }
    end
    body = texts.map { |text| "#{text}\0" }.join
    size = 24 + (4 * needed.length) + body.bytesize
    segment = ["KDL1", size, needed.length, 0, offsets.last, 0, *offsets.first(needed.length)].pack("a4V*") + body
    write(name, section(1, "\0" * 200), section(11, "xKDL1\xFF\xFF\xFF\xFF is not a segment here".b + segment.b))
  end

  it "tells libraries, programs and other files apart" do
    (dir/"text").write "text"
    files = [library("a.so"), program("a"), (dir/"text").extend(described_class)]
    expect(files.map { |file| [file.dylib?, file.binary_executable?] })
      .to eq([[true, false], [false, true], [false, false]])
  end

  it "ignores a truncated module" do
    path = library("a.so", needed: ["libb.so"])
    path.binwrite(path.binread(20))
    expect(path.dynamically_linked_libraries).to eq([])
  end

  it "finds a program's libraries through its run path" do
    library("lib/libb.so.1")
    expect(program("bin/a", needed: ["libb.so.1", "libmissing.so"], rpath: "/none:#{dir}/lib")
      .dynamically_linked_libraries).to eq(["#{dir}/lib/libb.so.1", "libmissing.so"])
  end

  it "finds a library's libraries beside it and through its run paths" do
    library("other/libc.so")
    library("lib/libb.so")
    expect(library("lib/a.so", needed: ["libb.so", "libc.so"], rpaths: ["/none", "/none:$ORIGIN/../other"])
      .dynamically_linked_libraries).to eq(["#{dir}/lib/libb.so", "#{dir}/lib/../other/libc.so"])
  end

  it "returns run paths" do
    expect([program("a", rpath: "/a:/b").rpaths, library("a.so", rpaths: ["/a:/b", "/c"]).rpaths])
      .to eq([["/a", "/b"], ["/a", "/b", "/c"]])
  end
end
