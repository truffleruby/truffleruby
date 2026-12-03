# -*- encoding: utf-8 -*-
# frozen_string_literal: false
require_relative '../../spec_helper'

describe "String#setbyte" do
  it "returns an Integer" do
    "a".setbyte(0,1).should.is_a?(Integer)
  end

  it "modifies the receiver" do
    str = "glark"
    old_id = str.object_id
    str.setbyte(0,88)
    str.object_id.should == old_id
  end

  it "changes the byte at the given index to the new byte" do
    str = "a"
    str.setbyte(0,98)
    str.should == 'b'

    # copy-on-write case
    str1, str2 = "fooXbar".split("X")
    str2.setbyte(0, 50)
    str2.should == "2ar"
    str1.should == "foo"
  end

  it "allows changing bytes in multi-byte characters" do
    str = "\u{915}"
    str.setbyte(1,254)
    str.getbyte(1).should == 254
  end

  it "can invalidate a String's encoding" do
    str = "glark"
    str.valid_encoding?.should == true
    str.setbyte(2,253)
    str.valid_encoding?.should == false

    str = "ABC"
    str.setbyte(0, 0x20) # ' '
    str.should.valid_encoding?
    str.setbyte(0, 0xE3)
    str.should_not.valid_encoding?
  end

  it "regards a negative index as counting from the end of the String" do
    str = "hedgehog"
    str.setbyte(-3, 108)
    str.should == "hedgelog"

    # copy-on-write case
    str1, str2 = "fooXbar".split("X")
    str2.setbyte(-1, 50)
    str2.should == "ba2"
    str1.should == "foo"
  end

  it "raises an IndexError if the index is greater than the String bytesize" do
    -> { "?".setbyte(1, 97) }.should.raise(IndexError)
  end

  it "raises an IndexError if the negative index is greater magnitude than the String bytesize" do
    -> { "???".setbyte(-5, 97) }.should.raise(IndexError)
  end

  it "sets a byte at an index greater than String size" do
    chr = "\u{998}"
    chr.bytesize.should == 3
    chr.setbyte(2, 150)
    chr.should == "\xe0\xa6\x96"
  end

  it "does not modify the original string when using String.new" do
    str1 = "hedgehog"
    str2 = String.new(str1)
    str2.setbyte(0, 108)
    str2.should == "ledgehog"
    str2.should_not == "hedgehog"
    str1.should == "hedgehog"
    str1.should_not == "ledgehog"
  end

  it "raises a FrozenError if self is frozen" do
    str = "cold".freeze
    str.frozen?.should == true
    -> { str.setbyte(3,96) }.should.raise(FrozenError)
  end

  it "raises a TypeError unless the second argument is an Integer" do
    -> { "a".setbyte(0,'a') }.should.raise(TypeError)
  end

  it "calls #to_int to convert the index" do
    index = mock("setbyte index")
    index.should_receive(:to_int).and_return(1)

    str = "hat"
    str.setbyte(index, "i".ord)
    str.should == "hit"
  end

  it "calls to_int to convert the value" do
    value = mock("setbyte value")
    value.should_receive(:to_int).and_return("i".ord)

    str = "hat"
    str.setbyte(1, value)
    str.should == "hit"
  end

  it "updates the #hash of the String" do
    str = +"\0\0\0"
    str.setbyte(0, "a".ord)
    str.ascii_only?.should == true
    str.hash.should == "a\0\0".hash

    str.setbyte(0, "b".ord)
    str.should == "b\0\0"
    str.hash.should == "b\0\0".hash
    { "b\0\0" => 1 }[str].should == 1
  end

  it "updates the #hash of a String previously used as a Hash key" do
    counts = Hash.new(0)
    buffer = +"\0\0\0"

    [" ab", "abc", " ab"].each do |text|
      text.bytes.each_with_index { |byte, i| buffer.setbyte(i, byte) }
      counts[buffer] += 1
    end

    counts.should == { " ab" => 2, "abc" => 1 }
  end

  it "can set a byte at any index of a UTF-16 or UTF-32 String" do
    str = "ab".encode(Encoding::UTF_16LE)
    str.setbyte(1, 0xD8)
    str.bytes.should == [97, 0xD8, 98, 0]
    str.valid_encoding?.should == false
    str.setbyte(1, 1)
    str.should == "\u0161b".encode(Encoding::UTF_16LE)
    str.valid_encoding?.should == true

    str = "a".encode(Encoding::UTF_32BE)
    str.setbyte(2, 0x20)
    str.should == "\u2061".encode(Encoding::UTF_32BE)
  end
end
