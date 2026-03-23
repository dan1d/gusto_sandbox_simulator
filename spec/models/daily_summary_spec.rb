# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Models::DailySummary, :db do
  describe "validations" do
    it "is valid with required attributes" do
      summary = described_class.new(
        gusto_company_uuid: "test-uuid",
        business_date: Date.today,
      )
      expect(summary).to be_valid
    end

    it "requires gusto_company_uuid" do
      summary = described_class.new(gusto_company_uuid: nil, business_date: Date.today)
      expect(summary).not_to be_valid
      expect(summary.errors[:gusto_company_uuid]).to include("can't be blank")
    end

    it "requires business_date" do
      summary = described_class.new(gusto_company_uuid: "test", business_date: nil)
      expect(summary).not_to be_valid
      expect(summary.errors[:business_date]).to include("can't be blank")
    end

    it "enforces uniqueness of company + date" do
      described_class.create!(gusto_company_uuid: "comp-1", business_date: Date.new(2026, 3, 15))
      duplicate = described_class.new(gusto_company_uuid: "comp-1", business_date: Date.new(2026, 3, 15))
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:gusto_company_uuid]).to include("has already been taken")
    end
  end

  describe "scopes" do
    let!(:summary_a) do
      described_class.create!(gusto_company_uuid: "comp-1", business_date: Date.new(2026, 3, 10))
    end
    let!(:summary_b) do
      described_class.create!(gusto_company_uuid: "comp-1", business_date: Date.new(2026, 3, 11))
    end
    let!(:summary_c) do
      described_class.create!(gusto_company_uuid: "comp-2", business_date: Date.new(2026, 3, 10))
    end

    describe ".for_company" do
      it "returns summaries for specific company" do
        result = described_class.for_company("comp-1")
        expect(result).to include(summary_a, summary_b)
        expect(result).not_to include(summary_c)
      end
    end

    describe ".on_date" do
      it "returns summaries for specific date" do
        result = described_class.on_date(Date.new(2026, 3, 10))
        expect(result).to include(summary_a, summary_c)
        expect(result).not_to include(summary_b)
      end
    end
  end
end
