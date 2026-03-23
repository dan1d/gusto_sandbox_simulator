# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Services::Gusto::CompanyService do
  subject(:service) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }

  describe "#get_company" do
    let(:company_response) do
      {
        "name" => "Marios Pizzeria",
        "ein" => "12-3456789",
        "primary_signatory" => {
          "first_name" => "Mario",
          "last_name" => "Rossi",
        },
      }
    end

    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid")
        .to_return(status: 200, body: company_response.to_json)
    end

    it "fetches company details" do
      result = service.get_company
      expect(result["name"]).to eq("Marios Pizzeria")
      expect(result["ein"]).to eq("12-3456789")
    end

    it "accepts custom company_uuid" do
      stub_request(:get, "#{base_url}/companies/custom-uuid")
        .to_return(status: 200, body: company_response.to_json)

      result = service.get_company(company_uuid: "custom-uuid")
      expect(result["name"]).to eq("Marios Pizzeria")
    end
  end

  describe "#list_companies" do
    before do
      stub_request(:get, "#{base_url}/token_info")
        .to_return(status: 200, body: { "resource" => { "uuid" => "test-uuid" } }.to_json)
    end

    it "fetches token info" do
      result = service.list_companies
      expect(result["resource"]["uuid"]).to eq("test-uuid")
    end
  end
end
