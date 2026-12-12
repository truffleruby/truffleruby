require_relative '../../spec_helper'
require_relative 'shared/arithmetic_coerce'

describe "Integer#*" do
  it_behaves_like :integer_arithmetic_coerce_not_rescue, :*

  context "fixnum" do
    it "returns self multiplied by the given Integer" do
      (4923 * 2).should == 9846
      (1342177 * 800).should == 1073741600
      (65536 * 65536).should == 4294967296

      (256 * bignum_value).should == 4722366482869645213696
      (6712 * 0.25).should == 1678.0
    end

    it "calls #coerce and #* if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")
      result = mock("result")

      obj.should_receive(:coerce).with(6).and_return([a, b])
      a.should_receive(:*).with(b).and_return(result)

      (6 * obj).should.equal?(result)
    end

    it "raises a TypeError when given a non-Integer" do
      -> {
        (obj = mock('10')).should_receive(:to_int).any_number_of_times.and_return(10)
        13 * obj
      }.should.raise(TypeError)
      -> { 13 * "10"    }.should.raise(TypeError)
      -> { 13 * :symbol }.should.raise(TypeError)
    end
  end

  context "bignum" do
    before :each do
      @bignum = bignum_value(772)
    end

    it "returns self multiplied by the given Integer" do
      (@bignum * (1/bignum_value(0xffff).to_f)).should be_close(1.0, TOLERANCE)
      (@bignum * (1/bignum_value(0xffff).to_f)).should be_close(1.0, TOLERANCE)
      (@bignum * 10).should == 184467440737095523880
      (@bignum * (@bignum - 40)).should == 340282366920938491207277694290934407024
    end

    it "calls #coerce and #* if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")
      result = mock("result")

      obj.should_receive(:coerce).with(@bignum).and_return([a, b])
      a.should_receive(:*).with(b).and_return(result)

      (@bignum * obj).should.equal?(result)
    end

    it "raises a TypeError when given a non-Integer" do
      -> { @bignum * mock('10') }.should.raise(TypeError)
      -> { @bignum * "10" }.should.raise(TypeError)
      -> { @bignum * :symbol }.should.raise(TypeError)
    end
  end
end
