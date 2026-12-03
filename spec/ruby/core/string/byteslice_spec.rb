# encoding: binary
require_relative '../../spec_helper'
require_relative 'fixtures/classes'
require_relative 'shared/slice'

describe "String#byteslice" do
  it "needs to reviewed for spec completeness"

  it_behaves_like :string_slice, :byteslice
end

describe "String#byteslice with index, length" do
  it_behaves_like :string_slice_index_length, :byteslice
end

describe "String#byteslice with Range" do
  it_behaves_like :string_slice_range, :byteslice
end

describe "String#byteslice on non ASCII strings" do
  it "returns byteslice of unicode strings" do
    "\u3042".byteslice(1).should == "\x81".dup.force_encoding("UTF-8")
    "\u3042".byteslice(1, 2).should == "\x81\x82".dup.force_encoding("UTF-8")
    "\u3042".byteslice(1..2).should == "\x81\x82".dup.force_encoding("UTF-8")
    "\u3042".byteslice(-1).should == "\x82".dup.force_encoding("UTF-8")
  end

  it "returns a String in the same encoding as self" do
    "ruby".encode("UTF-8").slice(0).encoding.should == Encoding::UTF_8
    "ruby".encode("US-ASCII").slice(0).encoding.should == Encoding::US_ASCII
    "ruby".encode("Windows-1251").slice(0).encoding.should == Encoding::Windows_1251
  end

  it "can slice at any byte offset and with any byte length for UTF-16 and UTF-32 strings" do
    utf16 = "a\x00b\x00".dup.force_encoding(Encoding::UTF_16LE)
    slice = utf16.byteslice(1, 2)
    slice.encoding.should == Encoding::UTF_16LE
    slice.bytes.should == [0, 98]
    slice.should == "\u6200".encode(Encoding::UTF_16LE)
    utf16.byteslice(1, 1).bytes.should == [0]
    utf16.byteslice(1, 1).valid_encoding?.should == false
    utf16.byteslice(0, 3).bytes.should == [97, 0, 98]
    utf16.byteslice(1..).bytes.should == [0, 98, 0]

    utf16be = "\x00a\x00b".dup.force_encoding(Encoding::UTF_16BE)
    utf16be.byteslice(1, 2).bytes.should == [97, 0]

    utf32 = "a\x00\x00\x00b\x00\x00\x00".dup.force_encoding(Encoding::UTF_32LE)
    (1..3).each do |offset|
      slice = utf32.byteslice(offset, 4)
      slice.encoding.should == Encoding::UTF_32LE
      slice.bytes.should == utf32.bytes[offset, 4]
    end
    utf32.byteslice(2, 3).bytes.should == [0, 0, 98]

    utf32be = "\x00\x00\x00a\x00\x00\x00b".dup.force_encoding(Encoding::UTF_32BE)
    utf32be.byteslice(3, 2).bytes.should == [97, 0]
  end
end
