# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Models::BusinessType, :db do
  describe "validations" do
    it "is valid with required attributes" do
      bt = build(:business_type)
      expect(bt).to be_valid
    end

    it "requires key" do
      bt = build(:business_type, key: nil)
      expect(bt).not_to be_valid
      expect(bt.errors[:key]).to include("can't be blank")
    end

    it "requires name" do
      bt = build(:business_type, name: nil)
      expect(bt).not_to be_valid
      expect(bt.errors[:name]).to include("can't be blank")
    end

    it "requires industry" do
      bt = build(:business_type, industry: nil)
      expect(bt).not_to be_valid
      expect(bt.errors[:industry]).to include("can't be blank")
    end

    it "enforces unique key" do
      create(:business_type, key: "restaurant")
      duplicate = build(:business_type, key: "restaurant")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:key]).to include("has already been taken")
    end
  end

  describe "associations" do
    it "has many employees" do
      bt = create(:business_type, key: "test_assoc")
      create(:employee, business_type: bt)

      expect(bt.employees.count).to eq(1)
    end

    it "destroys dependent employees" do
      bt = create(:business_type, key: "test_destroy")
      create(:employee, business_type: bt)

      expect { bt.destroy }.to change(GustoSandboxSimulator::Models::Employee, :count).by(-1)
    end
  end
end
