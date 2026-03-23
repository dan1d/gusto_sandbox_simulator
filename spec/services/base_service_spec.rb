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

  describe "#endpoint" do
    it "prepends v1/ to the path" do
      result = service.send(:endpoint, "companies/123")
      expect(result).to eq("v1/companies/123")
    end
  end

  describe "#request with DELETE method" do
    before do
      stub_request(:delete, "#{base_url}/employees/emp-1")
        .to_return(status: 204, body: nil)
    end

    it "sends delete request" do
      result = service.send(:request, :delete, "employees/emp-1")
      expect(result).to be_nil
    end
  end

  describe "#request with unsupported HTTP method" do
    it "raises ApiError wrapping ArgumentError" do
      expect do
        service.send(:request, :patch, "companies/test")
      end.to raise_error(GustoSandboxSimulator::ApiError, /Unsupported HTTP method/)
    end
  end

  describe "#request with invalid JSON response" do
    before do
      stub_request(:get, "#{base_url}/companies/bad-json")
        .to_return(status: 200, body: "not json at all")
    end

    it "raises ApiError" do
      expect do
        service.send(:request, :get, "companies/bad-json")
      end.to raise_error(GustoSandboxSimulator::ApiError, /Invalid JSON/)
    end
  end

  describe "#request with non-JSON error response body" do
    before do
      stub_request(:get, "#{base_url}/companies/html-error")
        .to_return(status: 500, body: "<html>Internal Server Error</html>")
    end

    it "raises ApiError with body as message" do
      expect do
        service.send(:request, :get, "companies/html-error")
      end.to raise_error(GustoSandboxSimulator::ApiError, /500/)
    end
  end

  describe "#request with query params" do
    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid/payrolls")
        .with(query: { "processed" => "true" })
        .to_return(status: 200, body: [].to_json)
    end

    it "appends query params to URL" do
      result = service.send(:request, :get, "companies/test-company-uuid/payrolls",
                            params: { processed: "true" })
      expect(result).to eq([])
    end
  end

  describe "#request with full URL" do
    before do
      stub_request(:get, "https://custom.api.com/v1/test")
        .to_return(status: 200, body: { "ok" => true }.to_json)
    end

    it "uses the full URL without prepending base" do
      result = service.send(:request, :get, "https://custom.api.com/v1/test")
      expect(result).to eq("ok" => true)
    end
  end

  describe "#request audit logging" do
    context "when database is connected" do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid")
          .to_return(status: 200, body: { "name" => "Test" }.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(true)
      end

      it "creates an API request record" do
        expect(GustoSandboxSimulator::Models::ApiRequest).to receive(:create!).with(
          hash_including(http_method: "GET", response_status: 200),
        )
        service.send(:request, :get, "companies/test-company-uuid",
                      resource_type: "Company", resource_id: "test-company-uuid")
      end
    end

    context "when audit logging fails" do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid")
          .to_return(status: 200, body: { "name" => "Test" }.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(true)
        allow(GustoSandboxSimulator::Models::ApiRequest).to receive(:create!)
          .and_raise(StandardError, "DB write failed")
      end

      it "does not raise and returns the API result" do
        result = service.send(:request, :get, "companies/test-company-uuid")
        expect(result).to eq("name" => "Test")
      end
    end
  end

  describe "#request StandardError handling" do
    before do
      allow(service).to receive(:execute_request).and_raise(StandardError, "Connection refused")
      allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
    end

    it "raises ApiError wrapping the original error" do
      expect do
        service.send(:request, :get, "companies/test")
      end.to raise_error(GustoSandboxSimulator::ApiError, "Connection refused")
    end
  end

  describe "#request with PUT and nil payload" do
    before do
      stub_request(:put, "#{base_url}/companies/test-company-uuid/payrolls/pay-1/submit")
        .to_return(status: 200, body: { "ok" => true }.to_json)
    end

    it "sends the request without body" do
      result = service.send(:request, :put, "companies/test-company-uuid/payrolls/pay-1/submit")
      expect(result).to eq("ok" => true)
    end
  end

  describe "#request with POST and nil payload" do
    before do
      stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
        .to_return(status: 201, body: { "uuid" => "emp-1" }.to_json)
    end

    it "sends the request without body" do
      result = service.send(:request, :post, "companies/test-company-uuid/employees")
      expect(result).to eq("uuid" => "emp-1")
    end
  end

  describe "#request audit logging with error response" do
    before do
      stub_request(:get, "#{base_url}/companies/err-uuid")
        .to_return(status: 404, body: { "message" => "Not found" }.to_json)

      allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(true)
      allow(GustoSandboxSimulator::Models::ApiRequest).to receive(:create!)
    end

    it "audits the error response" do
      expect do
        service.send(:request, :get, "companies/err-uuid")
      end.to raise_error(GustoSandboxSimulator::ApiError)

      expect(GustoSandboxSimulator::Models::ApiRequest).to have_received(:create!)
        .with(hash_including(response_status: 404, error_message: /404/))
    end
  end

  describe "#request audit logging without company_uuid" do
    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid")
        .to_return(status: 200, body: { "name" => "Test" }.to_json)

      allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(true)

      config = service.config
      allow(config).to receive(:company_uuid).and_return(nil)
      allow(GustoSandboxSimulator::Models::ApiRequest).to receive(:create!)
    end

    it "does not include gusto_company_uuid when nil" do
      service.send(:request, :get, "companies/test-company-uuid")
      expect(GustoSandboxSimulator::Models::ApiRequest).to have_received(:create!)
        .with(hash_not_including(:gusto_company_uuid))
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
