require_relative '../../spec_helper'

describe "Time#ceil" do
  before do
    @time = Time.utc(2010, 3, 30, 5, 43, "25.0123456789".to_r)
  end

  it "defaults to ceiling to 0 places" do
    @time.ceil.should == Time.utc(2010, 3, 30, 5, 43, 26.to_r)
  end

  it "ceils to 0 decimal places with an explicit argument" do
    @time.ceil(0).should == Time.utc(2010, 3, 30, 5, 43, 26.to_r)
  end

  it "ceils to 0 decimal places when nil is given" do
    @time.ceil(nil).should == Time.utc(2010, 3, 30, 5, 43, 26.to_r)
  end

  it "ceils to 2 decimal places with an explicit argument" do
    @time.ceil(2).should == Time.utc(2010, 3, 30, 5, 43, "25.02".to_r)
  end

  it "ceils to 4 decimal places with an explicit argument" do
    @time.ceil(4).should == Time.utc(2010, 3, 30, 5, 43, "25.0124".to_r)
  end

  it "ceils to 7 decimal places with an explicit argument" do
    @time.ceil(7).should == Time.utc(2010, 3, 30, 5, 43, "25.0123457".to_r)
  end

  it "converts the number of decimal places with #to_int" do
    places = mock('places')
    places.should_receive(:to_int).and_return(7)
    @time.ceil(places).should == Time.utc(2010, 3, 30, 5, 43, "25.0123457".to_r)
  end

  it "raises an ArgumentError for a negative number of decimal places" do
    -> { @time.ceil(-1) }.should.raise(ArgumentError, "negative ndigits given")
  end

  it "returns an instance of Time, even if #ceil is called on a subclass" do
    subclass = Class.new(Time)
    instance = subclass.at(0)
    instance.class.should.equal? subclass
    instance.ceil.should.instance_of?(Time)
  end

  it "copies own timezone to the returning value" do
    @time.zone.should == @time.ceil.zone

    time = with_timezone "JST-9" do
      Time.at 0, 1
    end

    time.zone.should == time.ceil.zone
  end
end
