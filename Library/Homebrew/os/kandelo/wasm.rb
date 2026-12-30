# typed: strict
# frozen_string_literal: true

# {Pathname} extension for dealing with Kandelo's programs and shared
# libraries, which are WebAssembly modules.
# @see https://github.com/Automattic/kandelo/blob/develop/docs/program-extensions.md
module WasmShim
  extend T::Helpers

  requires_ancestor { Pathname }

  # Where Kandelo's C library looks after the run paths.
  SYSTEM_DIRECTORIES = %w[/lib /usr/local/lib /usr/lib].freeze
  private_constant :SYSTEM_DIRECTORIES

  # Kinds of library metadata in the WebAssembly dynamic linking convention.
  LIBRARY_NEEDED = 2
  LIBRARY_RUN_PATH = 5
  private_constant :LIBRARY_NEEDED, :LIBRARY_RUN_PATH

  # What the linker records in a module for the C library's loader.
  class Metadata < T::Struct
    const :library, T::Boolean
    const :needed, T::Array[String]
    const :rpaths, T::Array[String]
  end
  private_constant :Metadata

  # Reads little-endian integers and strings from a module's bytes.
  class Reader
    sig { returns(Integer) }
    attr_reader :position

    sig { params(data: String).void }
    def initialize(data)
      @data = data
      @position = T.let(0, Integer)
    end

    # A LEB128 number.
    sig { returns(Integer) }
    def number
      value = shift = 0
      loop do
        byte = @data.getbyte(position)
        raise EOFError if byte.nil?

        @position += 1
        value |= (byte & 0x7f) << shift
        return value if byte < 0x80

        shift += 7
      end
    end

    sig { params(size: Integer).returns(String) }
    def bytes(size)
      string = @data.byteslice(position, size)
      raise EOFError if string.nil? || string.bytesize < size

      @position += size
      string
    end

    # A string after its length.
    sig { returns(String) }
    def string = bytes(number).force_encoding(Encoding::UTF_8)

    # The lists of strings among the rest of a library's metadata, by kind.
    sig { returns(T::Hash[Integer, T::Array[String]]) }
    def string_lists
      lists = T.let({}, T::Hash[Integer, T::Array[String]])
      while position < @data.bytesize
        kind = number
        following = number + position
        lists[kind] = Array.new(number) { string } if [LIBRARY_NEEDED, LIBRARY_RUN_PATH].include?(kind)
        @position = following
      end
      lists
    end
  end
  private_constant :Reader

  MAGIC_NUMBER = "\0asm\1\0\0\0"
  CUSTOM_SECTION = 0
  DATA_SECTION = 11
  # A section's ID and LEB128 size.
  SECTION_HEADER_MAX_BYTESIZE = 6
  LIBRARY_SECTION = "dylink.0"
  PROGRAM_SEGMENT_MAGIC = "KDL1"
  PROGRAM_SEGMENT_HEADER_BYTESIZE = 24
  private_constant :MAGIC_NUMBER, :CUSTOM_SECTION, :DATA_SECTION, :SECTION_HEADER_MAX_BYTESIZE,
                   :LIBRARY_SECTION, :PROGRAM_SEGMENT_MAGIC, :PROGRAM_SEGMENT_HEADER_BYTESIZE

  sig { params(path: T.anything).void }
  def initialize(path)
    @wasm_metadata = T.let(nil, T.nilable(Metadata))

    super
  end

  sig { returns(T::Boolean) }
  def dylib? = wasm_metadata&.library == true

  sig { returns(T::Boolean) }
  def binary_executable? = wasm_metadata&.library == false

  sig { returns(T::Array[String]) }
  def rpaths = wasm_metadata&.rpaths.to_a

  sig { params(except: Symbol, resolve_variable_references: T::Boolean).returns(T::Array[String]) }
  def dynamically_linked_libraries(except: :none, resolve_variable_references: true)
    wasm_metadata&.needed.to_a.map { |library| find_library(library) }
  end

  private

  # The file the C library loads for `library`, or its name if none is found.
  sig { params(library: String).returns(String) }
  def find_library(library)
    return library if library.start_with?("/")

    # A library's own dependencies are first looked for beside it.
    directories = dylib? ? [dirname.to_s] : []
    directories += rpaths.map { |rpath| rpath.gsub(/\$(?:ORIGIN\b|{ORIGIN})/, dirname.to_s) }
    directories += SYSTEM_DIRECTORIES
    directories.map { |directory| "#{directory}/#{library}" }.find { |path| File.exist?(path) } || library
  end

  sig { returns(T.nilable(Metadata)) }
  def wasm_metadata
    @wasm_metadata ||= open("rb") { |file| read_wasm_metadata(file) } if file?
  end

  sig { params(file: File).returns(T.nilable(Metadata)) }
  def read_wasm_metadata(file)
    return if file.read(MAGIC_NUMBER.bytesize) != MAGIC_NUMBER.b

    position = MAGIC_NUMBER.bytesize
    # A library's metadata is its first section.
    first = T.let(true, T::Boolean)
    while (header = file.pread(SECTION_HEADER_MAX_BYTESIZE, position))
      reader = Reader.new(header)
      section = reader.bytes(1).ord
      size = reader.number
      position += reader.position
      if section == DATA_SECTION
        return read_program_metadata(file.pread(size, position))
      elsif first && section == CUSTOM_SECTION
        reader = Reader.new(file.pread(size, position))
        if reader.string == LIBRARY_SECTION
          strings = reader.string_lists
          return Metadata.new(library: true, needed: strings.fetch(LIBRARY_NEEDED, []),
                              rpaths: strings.fetch(LIBRARY_RUN_PATH, []).flat_map { |rpath| rpath.split(":") })
        end
      end

      first = false
      position += size
      break if position >= file.size
    end
    Metadata.new(library: false, needed: [], rpaths: [])
  rescue EOFError
    nil
  end

  # The segment Kandelo's linker writes: 32-bit words, then the text that they
  # give the offsets of.
  sig { params(data: String).returns(Metadata) }
  def read_program_metadata(data)
    start = 0
    while (offset = data.byteindex(PROGRAM_SEGMENT_MAGIC, start))
      header = data.byteslice(offset, PROGRAM_SEGMENT_HEADER_BYTESIZE).to_s
      break if header.bytesize < PROGRAM_SEGMENT_HEADER_BYTESIZE

      size, library_count, _, rpath = header.unpack("x4V4").map { |word| Integer(word) }
      names_end = PROGRAM_SEGMENT_HEADER_BYTESIZE + (4 * library_count.to_i)
      # The magic number can also be part of a program's own data, such as that
      # of a program that reads these segments. What follows it is then not a header.
      if size.to_i.between?(names_end, data.bytesize - offset)
        segment = data.byteslice(offset, size.to_i).to_s
        names = segment.byteslice(PROGRAM_SEGMENT_HEADER_BYTESIZE...names_end).to_s.unpack("V*")
        if [*names, rpath].all? { |at| at.to_i < segment.bytesize }
          text = ->(at) { segment.byteslice(at..).to_s[/\A[^\0]*/n].to_s.force_encoding(Encoding::UTF_8) }
          rpaths = text.call(rpath).split(":") if rpath.to_i.positive?
          return Metadata.new(library: false, needed: names.map(&text), rpaths: rpaths.to_a)
        end
      end
      start = offset + 1
    end
    Metadata.new(library: false, needed: [], rpaths: [])
  end
end
