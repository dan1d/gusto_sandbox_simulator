# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator do
  it "has a version number" do
    expect(GustoSandboxSimulator::VERSION).not_to be_nil
  end

  describe ".configuration" do
    it "returns a Configuration instance" do
      expect(described_class.configuration).to be_a(GustoSandboxSimulator::Configuration)
    end
  end

  describe ".configure" do
    it "yields the configuration" do
      described_class.configure do |config|
        config.company_uuid = "custom-uuid"
      end

      expect(described_class.configuration.company_uuid).to eq("custom-uuid")
    end
  end

  describe ".logger" do
    it "delegates to configuration logger" do
      expect(described_class.logger).to be_a(Logger)
    end
  end

  describe ".root" do
    it "returns the gem root directory" do
      expect(described_class.root).to end_with("gusto_sandbox_simulator")
    end
  end
end
