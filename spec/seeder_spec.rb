# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Seeder, :db do
  describe ".seed!" do
    it "creates business types and employees" do
      result = described_class.seed!(business_type: :restaurant)
      expect(result[:business_types]).to eq(1)
      expect(result[:employees]).to eq(14)
    end

    it "is idempotent" do
      described_class.seed!(business_type: :restaurant)
      result = described_class.seed!(business_type: :restaurant)
      expect(result[:created]).to eq(0)
      expect(result[:found]).to eq(15) # 1 business type + 14 employees
    end
  end

  describe "#seed!" do
    subject(:seeder) { described_class.new }

    context "with restaurant business type" do
      it "creates the restaurant business type" do
        seeder.seed!(business_type: :restaurant)
        bt = GustoSandboxSimulator::Models::BusinessType.find_by(key: "restaurant")
        expect(bt).to be_present
        expect(bt.industry).to eq("food")
      end

      it "creates all 14 restaurant employees" do
        seeder.seed!(business_type: :restaurant)
        expect(GustoSandboxSimulator::Models::Employee.count).to eq(14)
      end

      it "creates employees with correct roles" do
        seeder.seed!(business_type: :restaurant)
        roles = GustoSandboxSimulator::Models::Employee.pluck(:role)
        expect(roles).to include("Head Chef", "Sous Chef", "Line Cook", "Server", "Bartender")
      end
    end

    context "with invalid business type" do
      it "raises ArgumentError" do
        expect { seeder.seed!(business_type: :invalid) }
          .to raise_error(ArgumentError, /Unknown business type/)
      end
    end

    context "with nil business type" do
      it "seeds all business types" do
        result = seeder.seed!(business_type: nil)
        expect(result[:business_types]).to eq(1)
      end
    end
  end
end
