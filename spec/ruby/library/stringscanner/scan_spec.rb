require_relative '../../spec_helper'
require 'strscan'

describe "StringScanner#scan" do
  before :each do
    @s = StringScanner.new("This is a test")
  end

  it "returns the matched string" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/.../).should == " is"
    @s.scan(//).should == ""
    @s.scan(/\s+/).should == " "
  end

  it "treats ^ as matching from the beginning of the current position" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/^\d/).should == nil
    @s.scan(/^\s/).should == " "
  end

  it "treats ^ as matching from the beginning of the current position when it's not the first character in the regexp" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/( is not|^ is a)/).should == " is a"
  end

  it "treats \\A as matching from the beginning of the current position" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/\A\d/).should == nil
    @s.scan(/\A\s/).should == " "
  end

  it "treats \\A as matching from the beginning of the current position when it's not the first character in the regexp" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/( is not|\A is a)/).should == " is a"
  end

  it "returns nil if there's no match" do
    @s.scan(/\d/).should == nil
  end

  it "returns nil when there is no more to scan" do
    @s.scan(/[\w\s]+/).should == "This is a test"
    @s.scan(/\w+/).should == nil
  end

  it "returns an empty string when the pattern matches empty" do
    @s.scan(/.*/).should == "This is a test"
    @s.scan(/.*/).should == ""
    @s.scan(/./).should == nil
  end

  it "treats String as the pattern itself" do
    @s.scan("this").should == nil
    @s.scan("This").should == "This"
  end

  it "raises a TypeError if pattern isn't a Regexp nor String" do
    -> { @s.scan(5)         }.should.raise(TypeError)
    -> { @s.scan(:test)     }.should.raise(TypeError)
    -> { @s.scan(mock('x')) }.should.raise(TypeError)
  end

  describe "#[] successive call with a capture group name" do
    it "returns matched substring when matching succeeded" do
      @s.scan(/(?<a>This)/)
      @s.should.matched?
      @s[:a].should == "This"
    end

    it "returns nil when matching failed" do
      @s.scan(/(?<a>2008)/)
      @s.should_not.matched?
      @s[:a].should == nil
    end
  end
end

describe "StringScanner#scan with fixed_anchor: true" do
  before :each do
    @s = StringScanner.new("This\nis\na\ntest", fixed_anchor: true)
  end

  it "returns the matched string" do
    @s.scan(/\w+/).should == "This"
    @s.scan(/.../m).should == "\nis"
    @s.scan(//).should == ""
    @s.scan(/\s+/).should == "\n"
  end

  it "treats ^ as matching from the beginning of line" do
    @s.scan(/\w+\n/).should == "This\n"
    @s.scan(/^\w/).should == "i"
    @s.scan(/^\w/).should == nil
  end

  it "treats \\A as matching from the beginning of string" do
    @s.scan(/\A\w/).should == "T"
    @s.scan(/\A\w/).should == nil
  end
end

describe "StringScanner#scan with a UTF-16 String" do
  it "can match at a position which is not a character boundary of the String" do
    s = StringScanner.new("a\x00b\x00".dup.force_encoding(Encoding::UTF_16LE))
    s.pos = 1

    s.scan(Regexp.new("\u6200".encode(Encoding::UTF_16LE))).should == "\u6200".encode(Encoding::UTF_16LE)
    s.pos.should == 3
    s.matched.bytes.should == [0, 98]
    s.pre_match.bytes.should == [97]
    s.post_match.bytes.should == [0]
    s.rest.bytes.should == [0]
  end
end
