require_relative '../../spec_helper'
require_relative 'shared/comparison_coerce'

describe "Integer#>" do
  it_behaves_like :integer_comparison_coerce_not_rescue, :>

  context "fixnum" do
    it "returns true if self is greater than the given argument" do
      (13 > 2).should == true
      (-500 > -600).should == true

      (1 > 5).should == false
      (5 > 5).should == false

      (900 > bignum_value).should == false
      (5 > 4.999).should == true
    end

    it "calls #coerce and #> if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")

      obj.should_receive(:coerce).with(5).and_return([a, b])
      a.should_receive(:>).with(b).and_return(true)

      (5 > obj).should == true
    end

    it "raises an ArgumentError when given a non-Integer" do
      -> { 5 > "4"       }.should.raise(ArgumentError)
      -> { 5 > mock('x') }.should.raise(ArgumentError)
    end
  end

  context "bignum" do
    before :each do
      @bignum = bignum_value(732)
    end

    it "returns true if self is greater than the given argument" do
      (@bignum > (@bignum - 1)).should == true
      (@bignum > 14.6).should == true
      (@bignum > 10).should == true

      (@bignum > (@bignum + 500)).should == false
    end

    it "raises an ArgumentError when given a non-Integer" do
      -> { @bignum > "4" }.should.raise(ArgumentError)
      -> { @bignum > mock('str') }.should.raise(ArgumentError)
    end

    it "calls #coerce and #> if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")

      obj.should_receive(:coerce).with(@bignum).and_return([a, b])
      a.should_receive(:>).with(b).and_return(true)

      (@bignum > obj).should == true
    end
  end
end
