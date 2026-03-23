# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Services::BaseService do
  subject(:service) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }

  describe "#initialize" do
    it "uses default configuration" do
      expect(service.config).to be_a(GustoSandboxSimulator::Configuration)
    end

    it "validates configuration" do
      ENV["GUSTO_ACCESS_TOKEN"] = nil
      GustoSandboxSimulator.configuration = nil

      expect { described_class.new }.to raise_error(GustoSandboxSimulator::ConfigurationError)
    end
  end

  describe "#request" do
    let(:response_body) { { "name" => "Test Company" }.to_json }

    context "with GET request" do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid")
          .to_return(status: 200, body: response_body, headers: { "Content-Type" => "application/json" })
      end

      it "returns parsed response" do
        result = service.send(:request, :get, "companies/test-company-uuid")
        expect(result).to eq("name" => "Test Company")
      end
    end

    context "with POST request" do
      let(:payload) { { first_name: "John", last_name: "Doe" } }

      before do
        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "emp-1" }.to_json)
      end

      it "sends JSON payload" do
        result = service.send(:request, :post, "companies/test-company-uuid/employees", payload: payload)
        expect(result).to eq("uuid" => "emp-1")
      end
    end

    context "with API error" do
      before do
        stub_request(:get, "#{base_url}/companies/bad-uuid")
          .to_return(status: 404, body: { "message" => "Not found" }.to_json)
      end

      it "raises ApiError" do
        expect do
          service.send(:request, :get, "companies/bad-uuid")
        end.to raise_error(GustoSandboxSimulator::ApiError, /404/)
      end
    end

    context "with network error" do
      before do
        stub_request(:get, "#{base_url}/companies/timeout")
          .to_timeout
      end

      it "raises ApiError" do
        expect do
          service.send(:request, :get, "companies/timeout")
        end.to raise_error(GustoSandboxSimulator::ApiError)
      end
    end
  end

  describe "#with_api_fallback" do
    it "returns block result on success" do
      result = service.send(:with_api_fallback, fallback: "default") { "success" }
      expect(result).to eq("success")
    end

    it "returns fallback on ApiError" do
      result = service.send(:with_api_fallback, fallback: "default") do
        raise GustoSandboxSimulator::ApiError, "boom"
      end
      expect(result).to eq("default")
    end

    it "returns fallback on StandardError" do
      result = service.send(:with_api_fallback, fallback: "default") do
        raise StandardError, "boom"
      end
      expect(result).to eq("default")
    end
  end
end
