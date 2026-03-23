# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Services::Gusto::ServicesManager do
  subject(:manager) { described_class.new }

  describe "#company" do
    it "returns a CompanyService" do
      expect(manager.company).to be_a(GustoSandboxSimulator::Services::Gusto::CompanyService)
    end

    it "memoizes the service" do
      expect(manager.company).to be(manager.company)
    end
  end

  describe "#employee" do
    it "returns an EmployeeService" do
      expect(manager.employee).to be_a(GustoSandboxSimulator::Services::Gusto::EmployeeService)
    end
  end

  describe "#payroll" do
    it "returns a PayrollService" do
      expect(manager.payroll).to be_a(GustoSandboxSimulator::Services::Gusto::PayrollService)
    end
  end

  describe "#clear_services" do
    it "clears cached service instances" do
      original = manager.company
      manager.clear_services
      expect(manager.company).not_to be(original)
    end
  end

  describe "thread safety" do
    it "returns the same service from concurrent access" do
      services = Array.new(5) do
        Thread.new { manager.company }
      end.map(&:value)

      expect(services.uniq.size).to eq(1)
    end
  end
end
