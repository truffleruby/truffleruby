require_relative '../../spec_helper'

describe "Complex#fdiv" do
  it "accepts a numeric argument" do
    -> { Complex(20).fdiv(2) }.should_not.raise(TypeError)
    -> { Complex(20).fdiv(2.0) }.should_not.raise(TypeError)
    -> { Complex(20).fdiv(bignum_value) }.should_not.raise(TypeError)
  end

  it "accepts a negative numeric argument" do
    -> { Complex(20).fdiv(-2) }.should_not.raise(TypeError)
    -> { Complex(20).fdiv(-2.0) }.should_not.raise(TypeError)
    -> { Complex(20).fdiv(-bignum_value) }.should_not.raise(TypeError)
  end

  it "raises a TypeError if passed a non-numeric argument" do
    -> { Complex(20).fdiv([]) }.should.raise(TypeError)
    -> { Complex(20).fdiv(:sym) }.should.raise(TypeError)
    -> { Complex(20).fdiv('s') }.should.raise(TypeError)
  end

  it "calls #coerce on a non-Numeric argument and #fdiv on the result" do
    x = mock("x")
    y = mock("y")
    result = mock("result")

    y.should_receive(:coerce).with(Complex(20)).and_return([x, y])
    x.should_receive(:fdiv).with(y).and_return(result)

    Complex(20).fdiv(y).should == result
  end

  it "returns Float parts" do
    Complex(11, 22).fdiv(3).should.eql?(Complex(11.fdiv(3), 22.fdiv(3)))
    Complex(10, 20).fdiv(2).should.eql?(Complex(5.0, 10.0))
    Complex(1, 2).fdiv(Rational(1, 3)).should.eql?(Complex(3.0, 6.0))
    Complex(-30, 40).fdiv(Complex(1, 2)).should.eql?(Complex(10.0, 20.0))
  end

  it "sets the real part to NaN if self's real part is NaN" do
    Complex(nan_value).fdiv(2).real.nan?.should == true
  end

  it "sets the imaginary part to NaN if self's imaginary part is NaN" do
    Complex(2, nan_value).fdiv(2).imag.nan?.should == true
  end

  it "sets the real and imaginary part to NaN if self's real and imaginary parts are NaN" do
    Complex(nan_value, nan_value).fdiv(2).imag.nan?.should == true
    Complex(nan_value, nan_value).fdiv(2).real.nan?.should == true
  end

  it "sets the real and imaginary part to NaN if self's real part and the argument are both NaN" do
    Complex(nan_value, 2).fdiv(nan_value).imag.nan?.should == true
    Complex(nan_value, 2).fdiv(nan_value).real.nan?.should == true
  end

  it "sets the real and imaginary part to NaN if self's real part, self's imaginary part, and the argument are NaN" do
    Complex(nan_value, nan_value).fdiv(nan_value).imag.nan?.should == true
    Complex(nan_value, nan_value).fdiv(nan_value).real.nan?.should == true
  end

  it "sets the real part to Infinity if self's real part is Infinity" do
    Complex(infinity_value).fdiv(2).real.infinite?.should == 1
    Complex(infinity_value,2).fdiv(2).real.infinite?.should == 1
  end

  it "sets the imaginary part to Infinity if self's imaginary part is Infinity" do
    Complex(2, infinity_value).fdiv(2).imag.infinite?.should == 1
    Complex(2, infinity_value).fdiv(2).imag.infinite?.should == 1
  end

  it "sets the imaginary and real part to Infinity if self's imaginary and real parts are Infinity" do
    Complex(infinity_value, infinity_value).fdiv(2).real.infinite?.should == 1
    Complex(infinity_value, infinity_value).fdiv(2).imag.infinite?.should == 1
  end

  it "sets the real part to NaN and the imaginary part to NaN if self's imaginary part, self's real part, and the argument are Infinity" do
    Complex(infinity_value, infinity_value).fdiv(infinity_value).real.nan?.should == true
    Complex(infinity_value, infinity_value).fdiv(infinity_value).imag.nan?.should == true
  end
end

describe "Complex#fdiv with no imaginary part" do
  before :each do
    @numbers = [1, 5.43, 10, bignum_value, 99872.2918710].map{|n| [n,-n]}.flatten
  end

  it "returns a Complex number" do
    @numbers.each do |real|
      @numbers.each do |other|
        Complex(real).fdiv(other).should.instance_of?(Complex)
      end
    end
  end

  it "sets the real part to self's real part fdiv'd with the argument" do
    @numbers.each do |real|
      @numbers.each do |other|
        Complex(real).fdiv(other).real.should == real.fdiv(other)
      end
    end
  end

  it "sets the imaginary part to 0.0" do
    @numbers.each do |real|
      @numbers.each do |other|
        Complex(real).fdiv(other).imaginary.should == 0.0
      end
    end
  end
end

describe "Complex#fdiv with an imaginary part" do
  before :each do
    @numbers = [1, 5.43, 10, bignum_value, 99872.2918710].map{|n| [n,-n]}.flatten
  end

  it "returns a Complex number" do
    @numbers.each do |real|
      @numbers.each_with_index do |other,idx|
        Complex(
          real,@numbers[idx == 0 ? -1 : idx-1]
        ).fdiv(other).should.instance_of?(Complex)
      end
    end
  end

  it "sets the real part to self's real part fdiv'd with the argument" do
    @numbers.each do |real|
      @numbers.each_with_index do |other,idx|
        Complex(
          real,@numbers[idx == 0 ? -1 : idx-1]
        ).fdiv(other).real.should == real.fdiv(other)
      end
    end
  end

  it "sets the imaginary part to the imaginary part fdiv'd with the argument" do
    @numbers.each do |real|
      @numbers.each_with_index do |other,idx|
        im = @numbers[idx == 0 ? -1 : idx-1]
        Complex(real, im).fdiv(other).imag.should == im.fdiv(other)
      end
    end
  end
end
