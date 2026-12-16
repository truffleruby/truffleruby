require_relative '../../spec_helper'
require_relative 'fixtures/classes'
require_relative 'shared/slice'

describe "String#[]" do
  it_behaves_like :string_slice, :[]
end

describe "String#[] with index, length" do
  it_behaves_like :string_slice_index_length, :[]
end

describe "String#[] with Range" do
  it_behaves_like :string_slice_range, :[]
end

describe "String#[] with Regexp" do
  it_behaves_like :string_slice_regexp, :[]
end

describe "String#[] with Regexp, index" do
  it_behaves_like :string_slice_regexp_index, :[]
end

describe "String#[] with Regexp, group" do
  it_behaves_like :string_slice_regexp_group, :[]
end

describe "String#[] with String" do
  it_behaves_like :string_slice_string, :[]
end

describe "String#[] with Symbol" do
  it_behaves_like :string_slice_symbol, :[]
end

describe "String#[] with index, length" do
  it "treats each minimum character length of an incomplete character at the end as a character" do
    s = "a\x8F\xA1".dup.force_encoding("EUC-JP")
    s[1, 1].should == "\x8F".dup.force_encoding("EUC-JP")
    s[2, 1].should == "\xA1".dup.force_encoding("EUC-JP")
    s[-1, 1].should == "\xA1".dup.force_encoding("EUC-JP")
    s[1, 5].should == "\x8F\xA1".dup.force_encoding("EUC-JP")

    s = "a\x00\x3D\xD8\x00".dup.force_encoding("UTF-16LE")
    s[1, 1].should == "\x3D\xD8".dup.force_encoding("UTF-16LE")
    s[2, 1].should == "\x00".dup.force_encoding("UTF-16LE")
    s[-1, 1].should == "\x00".dup.force_encoding("UTF-16LE")
    s[1, 5].should == "\x3D\xD8\x00".dup.force_encoding("UTF-16LE")
  end
end
