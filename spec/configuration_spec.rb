# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Configuration do
  subject(:config) { described_class.new }

  describe "#initialize" do
    it "reads GUSTO_COMPANY_UUID from ENV" do
      expect(config.company_uuid).to eq("test-company-uuid")
    end

    it "reads GUSTO_ACCESS_TOKEN from ENV" do
      expect(config.access_token).to eq("test-access-token")
    end

    it "defaults to demo environment" do
      expect(config.environment).to eq("https://api.gusto-demo.com/")
    end

    it "defaults api_version" do
      expect(config.api_version).to eq("2024-04-01")
    end

    it "defaults business_type to restaurant" do
      expect(config.business_type).to eq(:restaurant)
    end
  end

  describe "#validate!" do
    context "when company_uuid is missing" do
      before { config.company_uuid = nil }

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(
          GustoSandboxSimulator::ConfigurationError, /GUSTO_COMPANY_UUID is required/
        )
      end
    end

    context "when access_token is missing" do
      before { config.access_token = nil }

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(
          GustoSandboxSimulator::ConfigurationError, /GUSTO_ACCESS_TOKEN is required/
        )
      end
    end

    context "when valid" do
      it "returns true" do
        expect(config.validate!).to be true
      end
    end
  end

  describe "#logger" do
    it "returns a Logger" do
      expect(config.logger).to be_a(Logger)
    end
  end

  describe "environment resolution" do
    it "resolves production environment" do
      ENV["GUSTO_ENVIRONMENT"] = "production"
      new_config = described_class.new
      expect(new_config.environment).to eq("https://api.gusto.com/")
    end

    it "resolves demo environment" do
      ENV["GUSTO_ENVIRONMENT"] = "demo"
      new_config = described_class.new
      expect(new_config.environment).to eq("https://api.gusto-demo.com/")
    end
  end

  describe ".database_url_from_file" do
    context "when file does not exist" do
      it "returns nil" do
        stub_const("#{described_class}::COMPANIES_FILE", "/nonexistent/.env.json")
        expect(described_class.database_url_from_file).to be_nil
      end
    end
  end
end
