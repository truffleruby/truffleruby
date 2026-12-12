require_relative '../../spec_helper'

describe "Complex#fdiv" do
  describe "with Complex" do
    it "divides according to the usual rule for complex numbers" do
      a = Complex((1 * 10) - (2 * 20), (1 * 20) + (2 * 10))
      b = Complex(1, 2)
      a.fdiv(b).should == Complex(10, 20)

      c = Complex((1.5 * 100.2) - (2.1 * -30.3), (1.5 * -30.3) + (2.1 * 100.2))
      d = Complex(1.5, 2.1)
      # remember the floating-point arithmetic
      c.fdiv(d).should be_close(Complex(100.2, -30.3), TOLERANCE)
    end

    it "returns Float parts even when they are whole numbers" do
      Complex(-30, 40).fdiv(Complex(1, 2)).should.eql?(Complex(10.0, 20.0))
      Complex(2, 3).fdiv(Complex(2, 3)).should.eql?(Complex(1.0, 0.0))
    end
  end

  describe "with Fixnum" do
    it "divides both parts of the Complex number" do
      Complex(20, 40).fdiv(2).should == Complex(10, 20)
      Complex(30, 30).fdiv(10).should == Complex(3, 3)
    end

    it "returns Infinity parts when given zero" do
      Complex(20, 40).fdiv(0).should == Complex(Float::INFINITY, Float::INFINITY)
    end

    it "produces Float parts" do
      Complex(5, 9).fdiv(2).should.eql?(Complex(2.5, 4.5))
    end

    it "returns Float parts when they are whole numbers" do
      Complex(20, 40).fdiv(2).should.eql?(Complex(10.0, 20.0))
      Complex(9, 8).fdiv(4).should.eql?(Complex(2.25, 2.0))
    end
  end

  describe "with Bignum" do
    it "divides both parts of the Complex number" do
      Complex(20, 40).fdiv(bignum_value).should.eql?(Complex(20.fdiv(bignum_value), 40.fdiv(bignum_value)))
    end
  end

  describe "with Float" do
    it "divides both parts of the Complex number" do
      Complex(3, 9).fdiv(1.5).should == Complex(2, 6)
      Complex(15, 16).fdiv(2.0).should be_close(Complex(7.5, 8), TOLERANCE)
    end

    it "returns Complex(Infinity, Infinity) when given zero" do
      Complex(20, 40).fdiv(0.0).real.infinite?.should == 1
      Complex(20, 40).fdiv(0.0).imag.infinite?.should == 1
      Complex(-20, 40).fdiv(0.0).real.infinite?.should == -1
      Complex(-20, 40).fdiv(0.0).imag.infinite?.should == 1
    end
  end

  describe "with Object" do
    it "tries to coerce self into other and calls #fdiv" do
      value = Complex(3, 9)
      a = mock("a")
      b = mock("b")
      result = mock("result")

      obj = mock("Object")
      obj.should_receive(:coerce).with(value).and_return([a, b])
      a.should_receive(:fdiv).with(b).and_return(result)

      value.fdiv(obj).should.equal?(result)
    end
  end

  describe "with a Numeric which responds to #real? with true" do
    it "returns Complex(real.fdiv(other), imag.fdiv(other))" do
      other = mock_numeric('other')
      real = mock_numeric('real')
      imag = mock_numeric('imag')
      other.should_receive(:real?).and_return(true)
      real.should_receive(:fdiv).with(other).and_return(1)
      imag.should_receive(:fdiv).with(other).and_return(2)
      Complex(real, imag).fdiv(other).should == Complex(1, 2)
    end
  end

  describe "with a Numeric which responds to #real? with false" do
    it "coerces the passed argument to Complex and divides the resulting elements" do
      complex = Complex(3, 0)
      other = mock_numeric('other')
      other.should_receive(:real?).any_number_of_times.and_return(false)
      other.should_receive(:coerce).with(complex).and_return([5, 2])
      complex.fdiv(other).should.eql?(2.5)
    end
  end

  # Legacy specs
  # TODO: review and clean up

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
