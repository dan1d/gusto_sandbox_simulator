# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Models::PayrollRun, :db do
  describe "validations" do
    it "is valid with required attributes" do
      payroll = build(:payroll_run)
      expect(payroll).to be_valid
    end

    it "requires gusto_company_uuid" do
      payroll = build(:payroll_run, gusto_company_uuid: nil)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:gusto_company_uuid]).to include("can't be blank")
    end

    it "requires pay_period_start" do
      payroll = build(:payroll_run, pay_period_start: nil)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:pay_period_start]).to include("can't be blank")
    end

    it "requires pay_period_end" do
      payroll = build(:payroll_run, pay_period_end: nil)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:pay_period_end]).to include("can't be blank")
    end

    it "requires check_date" do
      payroll = build(:payroll_run, check_date: nil)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:check_date]).to include("can't be blank")
    end

    it "requires gross_pay_cents to be non-negative" do
      payroll = build(:payroll_run, gross_pay_cents: -1)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:gross_pay_cents]).to include("must be greater than or equal to 0")
    end

    it "requires net_pay_cents to be non-negative" do
      payroll = build(:payroll_run, net_pay_cents: -1)
      expect(payroll).not_to be_valid
    end

    it "requires employee_taxes_cents to be non-negative" do
      payroll = build(:payroll_run, employee_taxes_cents: -1)
      expect(payroll).not_to be_valid
    end

    it "requires employer_taxes_cents to be non-negative" do
      payroll = build(:payroll_run, employer_taxes_cents: -1)
      expect(payroll).not_to be_valid
    end

    it "requires benefits_cents to be non-negative" do
      payroll = build(:payroll_run, benefits_cents: -1)
      expect(payroll).not_to be_valid
    end

    it "requires employee_count greater than 0" do
      payroll = build(:payroll_run, employee_count: 0)
      expect(payroll).not_to be_valid
      expect(payroll.errors[:employee_count]).to include("must be greater than 0")
    end

    it "enforces unique gusto_payroll_id" do
      create(:payroll_run, gusto_payroll_id: "pay-1",
                           pay_period_start: Date.new(2026, 1, 1),
                           pay_period_end: Date.new(2026, 1, 15))
      duplicate = build(:payroll_run, gusto_payroll_id: "pay-1",
                                      pay_period_start: Date.new(2026, 2, 1),
                                      pay_period_end: Date.new(2026, 2, 15))
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:gusto_payroll_id]).to include("has already been taken")
    end

    it "allows nil gusto_payroll_id" do
      payroll = build(:payroll_run, gusto_payroll_id: nil)
      expect(payroll).to be_valid
    end
  end

  describe "scopes" do
    let!(:processed) do
      create(:payroll_run, :processed, gusto_company_uuid: "comp-1",
                                       gusto_payroll_id: "pr-1",
                                       pay_period_start: Date.new(2026, 3, 1),
                                       pay_period_end: Date.new(2026, 3, 15))
    end
    let!(:pending) do
      create(:payroll_run, :pending, gusto_company_uuid: "comp-1",
                                     gusto_payroll_id: "pr-2",
                                     pay_period_start: Date.new(2026, 4, 1),
                                     pay_period_end: Date.new(2026, 4, 15))
    end
    let!(:other_company) do
      create(:payroll_run, gusto_company_uuid: "comp-2",
                           gusto_payroll_id: "pr-3",
                           pay_period_start: Date.new(2026, 5, 1),
                           pay_period_end: Date.new(2026, 5, 15))
    end

    describe ".processed" do
      it "returns only processed payrolls" do
        result = described_class.processed
        expect(result).to include(processed)
        expect(result).not_to include(pending)
      end
    end

    describe ".for_company" do
      it "returns payrolls for specific company" do
        result = described_class.for_company("comp-1")
        expect(result).to include(processed, pending)
        expect(result).not_to include(other_company)
      end
    end
  end

  describe "#gross_pay" do
    it "converts cents to dollars" do
      payroll = build(:payroll_run, gross_pay_cents: 1_500_000)
      expect(payroll.gross_pay).to eq(15_000.0)
    end
  end

  describe "#net_pay" do
    it "converts cents to dollars" do
      payroll = build(:payroll_run, net_pay_cents: 1_125_000)
      expect(payroll.net_pay).to eq(11_250.0)
    end
  end

  describe "#total_cost_cents" do
    it "sums gross pay, employer taxes, and benefits" do
      payroll = build(:payroll_run,
                      gross_pay_cents: 1_500_000,
                      employer_taxes_cents: 120_000,
                      benefits_cents: 80_000)
      expect(payroll.total_cost_cents).to eq(1_700_000)
    end
  end
end
