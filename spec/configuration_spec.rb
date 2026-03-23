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

    it "formats log messages with timestamp and severity" do
      formatter = config.logger.formatter
      result = formatter.call("INFO", Time.new(2026, 3, 22, 10, 30, 0), "test", "hello world")
      expect(result).to eq("[2026-03-22 10:30:00] INFO  | hello world\n")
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

    context "when file has object format with DATABASE_URL" do
      it "returns the URL" do
        data = { "DATABASE_URL" => "postgres://localhost/test", "companies" => [] }
        allow(File).to receive(:exist?).and_return(true)
        allow(File).to receive(:read).and_return(data.to_json)
        expect(described_class.database_url_from_file).to eq("postgres://localhost/test")
      end
    end

    context "when file has array format" do
      it "returns nil" do
        allow(File).to receive(:exist?).and_return(true)
        allow(File).to receive(:read).and_return([{ "GUSTO_COMPANY_UUID" => "x" }].to_json)
        expect(described_class.database_url_from_file).to be_nil
      end
    end

    context "when file has invalid JSON" do
      it "returns nil" do
        allow(File).to receive(:exist?).and_return(true)
        allow(File).to receive(:read).and_return("not json")
        expect(described_class.database_url_from_file).to be_nil
      end
    end
  end

  describe "#load_company" do
    let(:companies_data) do
      {
        "DATABASE_URL" => "postgres://localhost/test",
        "companies" => [
          { "GUSTO_COMPANY_UUID" => "comp-1", "GUSTO_ACCESS_TOKEN" => "token-1", "GUSTO_COMPANY_NAME" => "First" },
          { "GUSTO_COMPANY_UUID" => "comp-2", "GUSTO_ACCESS_TOKEN" => "token-2", "GUSTO_COMPANY_NAME" => "Second" },
        ],
      }
    end

    before do
      allow(File).to receive(:exist?).and_return(true)
      allow(File).to receive(:read).and_return(companies_data.to_json)
    end

    context "by company_uuid" do
      it "loads the matching company" do
        config.load_company(company_uuid: "comp-2")
        expect(config.company_uuid).to eq("comp-2")
        expect(config.access_token).to eq("token-2")
      end
    end

    context "by index" do
      it "loads the company at the given index" do
        config.load_company(index: 1)
        expect(config.company_uuid).to eq("comp-2")
      end
    end

    context "without arguments" do
      it "loads the first company" do
        config.load_company
        expect(config.company_uuid).to eq("comp-1")
      end
    end

    context "when company not found" do
      it "logs a warning" do
        config.load_company(company_uuid: "nonexistent")
        expect(config.company_uuid).to eq("test-company-uuid")
      end
    end

    context "when companies file is empty" do
      before do
        allow(File).to receive(:read).and_return({ "companies" => [] }.to_json)
      end

      it "returns self without changing config" do
        result = config.load_company(company_uuid: "comp-1")
        expect(result).to eq(config)
      end
    end

    context "when companies file has invalid JSON" do
      before do
        allow(File).to receive(:read).and_return("invalid json{")
      end

      it "returns self without changing config" do
        result = config.load_company
        expect(result).to eq(config)
      end
    end

    context "with access_token empty string" do
      let(:companies_data) do
        {
          "companies" => [
            { "GUSTO_COMPANY_UUID" => "comp-3", "GUSTO_ACCESS_TOKEN" => "", "GUSTO_COMPANY_NAME" => "Third" },
          ],
        }
      end

      it "does not overwrite existing access_token" do
        original_token = config.access_token
        config.load_company(company_uuid: "comp-3")
        expect(config.access_token).to eq(original_token)
      end
    end
  end

  describe "#available_companies" do
    context "with companies in file" do
      before do
        data = {
          "companies" => [
            { "GUSTO_COMPANY_UUID" => "c1", "GUSTO_COMPANY_NAME" => "Company 1" },
          ],
        }
        allow(File).to receive(:exist?).and_return(true)
        allow(File).to receive(:read).and_return(data.to_json)
      end

      it "returns array of company hashes" do
        companies = config.available_companies
        expect(companies).to eq([{ uuid: "c1", name: "Company 1" }])
      end
    end
  end

  describe "environment resolution" do
    it "resolves prod shorthand" do
      ENV["GUSTO_ENVIRONMENT"] = "prod"
      new_config = described_class.new
      expect(new_config.environment).to eq("https://api.gusto.com/")
    end
  end

  describe "#validate!" do
    context "when company_uuid is empty string" do
      before { config.company_uuid = "" }

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(GustoSandboxSimulator::ConfigurationError)
      end
    end

    context "when access_token is empty string" do
      before { config.access_token = "" }

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(GustoSandboxSimulator::ConfigurationError)
      end
    end
  end

  describe "log level parsing" do
    %w[DEBUG WARN ERROR FATAL].each do |level|
      it "parses #{level} log level" do
        ENV["LOG_LEVEL"] = level
        new_config = described_class.new
        expect(new_config.log_level).to eq(Logger.const_get(level))
      end
    end
  end

  describe "loading from .env.json on initialize" do
    context "when ENV has no company_uuid and .env.json has companies (array format)" do
      before do
        ENV["GUSTO_COMPANY_UUID"] = nil
        data = [{ "GUSTO_COMPANY_UUID" => "from-file", "GUSTO_ACCESS_TOKEN" => "file-token" }]
        allow(File).to receive(:exist?).and_return(true)
        allow(File).to receive(:read).and_return(data.to_json)
      end

      it "loads first company from file" do
        new_config = described_class.new
        expect(new_config.company_uuid).to eq("from-file")
      end
    end
  end
end
