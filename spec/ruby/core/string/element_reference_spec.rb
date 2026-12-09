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

describe "String#[] with an object that is not a Range" do
  it "uses the #begin, #end and #exclude_end? of the object, like a Range" do
    range = mock("range-like")
    range.should_receive(:begin).and_return(1)
    range.should_receive(:end).and_return(2)
    range.should_receive(:exclude_end?).and_return(false)
    "abcd"[range].should == "bc"
  end
end
