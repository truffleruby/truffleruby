require_relative '../../spec_helper'
require_relative 'shared/arithmetic_coerce'

describe "Integer#+" do
  it_behaves_like :integer_arithmetic_coerce_not_rescue, :+

  context "fixnum" do
    it "returns self plus the given Integer" do
      (491 + 2).should == 493
      (90210 + 10).should == 90220

      (9 + bignum_value).should == 18446744073709551625
      (1001 + 5.219).should == 1006.219
    end

    it "calls #coerce and #+ if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")
      result = mock("result")

      obj.should_receive(:coerce).with(6).and_return([a, b])
      a.should_receive(:+).with(b).and_return(result)

      (6 + obj).should.equal?(result)
    end

    it "calls #coerce and #+ even if #coerce is private" do
      obj = Object.new
      class << obj
        private def coerce(n)
          [n, 2]
        end
      end

      (6 + obj).should == 8
    end

    it "raises a TypeError when given a non-Integer" do
      -> {
        (obj = mock('10')).should_receive(:to_int).any_number_of_times.and_return(10)
        13 + obj
      }.should.raise(TypeError)
      -> { 13 + "10"    }.should.raise(TypeError)
      -> { 13 + :symbol }.should.raise(TypeError)
    end
  end

  context "bignum" do
    before :each do
      @bignum = bignum_value(76)
    end

    it "returns self plus the given Integer" do
      (@bignum + 4).should == 18446744073709551696
      (@bignum + 4.2).should be_close(18446744073709551696.2, TOLERANCE)
      (@bignum + bignum_value(3)).should == 36893488147419103311
    end

    it "calls #coerce and #+ if argument responds to #coerce" do
      a = mock("a")
      b = mock("b")
      obj = mock("obj")
      result = mock("result")

      obj.should_receive(:coerce).with(@bignum).and_return([a, b])
      a.should_receive(:+).with(b).and_return(result)

      (@bignum + obj).should.equal?(result)
    end

    it "calls #coerce and #+ even if #coerce is private" do
      obj = Object.new
      class << obj
        private def coerce(n)
          [n, 2]
        end
      end

      (@bignum + obj).should == @bignum + 2
    end

    it "raises a TypeError when given a non-Integer" do
      -> { @bignum + mock('10') }.should.raise(TypeError)
      -> { @bignum + "10" }.should.raise(TypeError)
      -> { @bignum + :symbol}.should.raise(TypeError)
    end
  end

  it "can be redefined" do
    code = <<~RUBY
      class Integer
        alias_method :old_plus, :+
        def +(other)
          self - other
        end
      end
      result = 1 + 2
      Integer.alias_method :+, :old_plus
      print result
    RUBY
    ruby_exe(code).should == "-1"
  end
end
