require_relative '../../spec_helper'

describe "Complex#<=>" do
  it "returns nil if either self or argument has imaginary part" do
    (Complex(5, 1) <=> Complex(2)).should == nil
    (Complex(1) <=> Complex(2, 1)).should == nil
    (5 <=> Complex(2, 1)).should == nil
  end

  it "returns nil if argument is not numeric" do
    (Complex(5, 1) <=> "cmp").should == nil
    (Complex(1) <=> "cmp").should == nil
    (Complex(1) <=> Object.new).should == nil
  end

  it "calls #coerce on a non-Numeric argument and compares the results" do
    x = mock("x")
    y = mock("y")

    y.should_receive(:coerce).with(Complex(5)).and_return([x, y])
    x.should_receive(:<=>).with(y).and_return(1)

    (Complex(5) <=> y).should == 1
  end

  it "returns 0, 1, or -1 if self and argument do not have imaginary part" do
    (Complex(5) <=> Complex(2)).should == 1
    (Complex(2) <=> Complex(3)).should == -1
    (Complex(2) <=> Complex(2)).should == 0

    (Complex(5) <=> 2).should == 1
    (Complex(2) <=> 3).should == -1
    (Complex(2) <=> 2).should == 0
  end
end
