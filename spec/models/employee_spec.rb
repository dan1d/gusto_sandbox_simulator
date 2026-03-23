# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Models::Employee, :db do
  describe "validations" do
    it "is valid with required attributes" do
      employee = build(:employee)
      expect(employee).to be_valid
    end

    it "requires first_name" do
      employee = build(:employee, first_name: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:first_name]).to include("can't be blank")
    end

    it "requires last_name" do
      employee = build(:employee, last_name: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:last_name]).to include("can't be blank")
    end

    it "requires role" do
      employee = build(:employee, role: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:role]).to include("can't be blank")
    end

    it "requires department" do
      employee = build(:employee, department: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:department]).to include("can't be blank")
    end

    it "requires compensation_type" do
      employee = build(:employee, compensation_type: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:compensation_type]).to include("can't be blank")
    end

    it "validates compensation_type inclusion" do
      employee = build(:employee, compensation_type: "contract")
      expect(employee).not_to be_valid
      expect(employee.errors[:compensation_type]).to include("is not included in the list")
    end

    it "allows hourly compensation_type" do
      employee = build(:employee, compensation_type: "hourly")
      expect(employee).to be_valid
    end

    it "allows salary compensation_type" do
      employee = build(:employee, compensation_type: "salary")
      expect(employee).to be_valid
    end

    it "requires rate_cents" do
      employee = build(:employee, rate_cents: nil)
      expect(employee).not_to be_valid
      expect(employee.errors[:rate_cents]).to include("can't be blank")
    end

    it "requires rate_cents to be greater than 0" do
      employee = build(:employee, rate_cents: 0)
      expect(employee).not_to be_valid
      expect(employee.errors[:rate_cents]).to include("must be greater than 0")
    end
  end

  describe "scopes" do
    let!(:bt) { create(:business_type, key: "scope_test") }
    let!(:hourly_employee) { create(:employee, business_type: bt, compensation_type: "hourly", active: true) }
    let!(:salaried_employee) do
      create(:employee, :head_chef, business_type: bt, compensation_type: "salary", active: true)
    end
    let!(:inactive_employee) do
      create(:employee, business_type: bt, first_name: "Inactive", last_name: "Person", active: false)
    end

    describe ".hourly" do
      it "returns only hourly employees" do
        result = described_class.hourly
        expect(result).to include(hourly_employee)
        expect(result).not_to include(salaried_employee)
      end
    end

    describe ".salaried" do
      it "returns only salaried employees" do
        result = described_class.salaried
        expect(result).to include(salaried_employee)
        expect(result).not_to include(hourly_employee)
      end
    end

    describe ".active" do
      it "returns only active employees" do
        result = described_class.active
        expect(result).to include(hourly_employee, salaried_employee)
        expect(result).not_to include(inactive_employee)
      end
    end
  end

  describe "#rate_dollars" do
    it "converts cents to dollars" do
      employee = build(:employee, rate_cents: 1_700)
      expect(employee.rate_dollars).to eq(17.0)
    end
  end

  describe "#annual_salary" do
    it "returns salary rate for salaried employees" do
      employee = build(:employee, compensation_type: "salary", rate_cents: 5_500_000)
      expect(employee.annual_salary).to eq(55_000.0)
    end

    it "estimates annual income for hourly employees at 2080 hours/year" do
      employee = build(:employee, compensation_type: "hourly", rate_cents: 1_700)
      expect(employee.annual_salary).to eq(17.0 * 2080)
    end
  end
end
