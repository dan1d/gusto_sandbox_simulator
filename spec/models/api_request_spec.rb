# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Models::ApiRequest, :db do
  describe "validations" do
    it "is valid with required attributes" do
      req = build(:api_request)
      expect(req).to be_valid
    end

    it "requires http_method" do
      req = build(:api_request, http_method: nil)
      expect(req).not_to be_valid
      expect(req.errors[:http_method]).to include("can't be blank")
    end

    it "requires url" do
      req = build(:api_request, url: nil)
      expect(req).not_to be_valid
      expect(req.errors[:url]).to include("can't be blank")
    end
  end

  describe "scopes" do
    let!(:recent_success) do
      create(:api_request, gusto_company_uuid: "comp-1", error_message: nil)
    end
    let!(:recent_error) do
      create(:api_request, gusto_company_uuid: "comp-1", error_message: "HTTP 404")
    end
    let!(:other_company) do
      create(:api_request, gusto_company_uuid: "comp-2")
    end

    describe ".recent" do
      it "orders by created_at descending" do
        result = described_class.recent
        expect(result.first).to eq(other_company)
      end
    end

    describe ".errors" do
      it "returns only requests with error messages" do
        result = described_class.errors
        expect(result).to include(recent_error)
        expect(result).not_to include(recent_success)
      end
    end

    describe ".for_company" do
      it "returns requests for specific company" do
        result = described_class.for_company("comp-1")
        expect(result).to include(recent_success, recent_error)
        expect(result).not_to include(other_company)
      end
    end
  end
end
