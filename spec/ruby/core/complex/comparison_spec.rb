require_relative '../../spec_helper'

describe "Complex#<=>" do
  context "with Complex" do
    it "returns nil if either self or argument has imaginary part" do
      (Complex(5, 1) <=> Complex(2)).should == nil
      (Complex(1) <=> Complex(2, 1)).should == nil
    end

    it "returns 0, 1, or -1 if self and argument do not have imaginary part" do
      (Complex(5) <=> Complex(2)).should == 1
      (Complex(2) <=> Complex(3)).should == -1
      (Complex(2) <=> Complex(2)).should == 0
    end
  end

  context "with Integer" do
    it "returns 0, 1, or -1 if self does not have imaginary part" do
      (Complex(5) <=> 2).should == 1
      (Complex(2) <=> 3).should == -1
      (Complex(2) <=> 2).should == 0
    end
  end

  context "with Numeric" do
    it "returns nil when self has an imaginary part" do
      other = mock_numeric("other")

      other.should_not_receive(:real?)
      other.should_not_receive(:coerce)

      (Complex(5, 1) <=> other).should == nil
    end

    context "when argument does not have an imaginary part" do
      it "compares real part with argument when self has no imaginary part" do
        other = mock_numeric("other")
        real = mock_numeric("real")

        other.should_receive(:real?).and_return(true)
        real.should_receive(:<=>).with(other).and_return(1)

        (Complex(real) <=> other).should == 1
      end
    end

    context "when argument has an imaginary part" do
      it "calls #coerce with self.real when self has no imaginary part" do
        a = mock("a")
        b = mock("b")
        other = mock_numeric("other")

        other.should_receive(:real?).and_return(false)
        other.should_receive(:coerce).with(5).and_return([a, b])
        a.should_receive(:<=>).with(b).and_return(1)

        (Complex(5) <=> other).should == 1
      end

      it "returns nil when #coerce returns nil" do
        other = mock_numeric("other")

        other.should_receive(:real?).and_return(false)
        other.should_receive(:coerce).with(5).and_return(nil)

        (Complex(5) <=> other).should == nil
      end
    end
  end

  context "with Object" do
    it "returns nil if argument does not respond to #coerce" do
      (Complex(5, 1) <=> "cmp").should == nil
      (Complex(1) <=> "cmp").should == nil
      (Complex(1) <=> Object.new).should == nil
    end

    it "calls #coerce and compares the results" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")

      obj.should_receive(:coerce).with(Complex(5, 1)).and_return([a, b])
      a.should_receive(:<=>).with(b).and_return(1)

      (Complex(5, 1) <=> obj).should == 1
    end

    it "returns nil when #coerce returns nil" do
      obj = mock("obj")
      obj.should_receive(:coerce).with(Complex(5)).and_return(nil)

      (Complex(5) <=> obj).should == nil
    end
  end
end
