# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Services::Gusto::PayrollService do
  subject(:service) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }
  let(:company_uuid) { "test-company-uuid" }

  describe "#list_payrolls" do
    let(:payrolls_response) do
      [
        {
          "payroll_id" => "pay-1",
          "pay_period" => { "start_date" => "2026-03-01", "end_date" => "2026-03-15" },
          "processed" => true,
          "totals" => { "gross_pay" => "15000.00" },
        },
      ]
    end

    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
        .to_return(status: 200, body: payrolls_response.to_json)
    end

    it "returns array of payrolls" do
      result = service.list_payrolls
      expect(result).to be_an(Array)
      expect(result.first["payroll_id"]).to eq("pay-1")
    end
  end

  describe "#list_payrolls with filters" do
    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls?processed=true&start_date=2026-03-01")
        .to_return(status: 200, body: [].to_json)
    end

    it "passes query params" do
      service.list_payrolls(start_date: "2026-03-01", processed: true)

      expect(WebMock).to have_requested(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
        .with(query: { start_date: "2026-03-01", processed: "true" })
    end
  end

  describe "#get_payroll" do
    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1")
        .to_return(status: 200, body: { "payroll_id" => "pay-1" }.to_json)
    end

    it "fetches payroll details" do
      result = service.get_payroll(payroll_id: "pay-1")
      expect(result["payroll_id"]).to eq("pay-1")
    end
  end

  describe "#update_payroll" do
    before do
      stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1")
        .to_return(status: 200, body: { "payroll_id" => "pay-1" }.to_json)
    end

    it "updates payroll compensations" do
      result = service.update_payroll(payroll_id: "pay-1", employee_compensations: [])
      expect(result["payroll_id"]).to eq("pay-1")
    end
  end

  describe "#submit_payroll" do
    before do
      stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1/submit")
        .to_return(status: 200, body: { "payroll_id" => "pay-1", "processed" => true }.to_json)
    end

    it "submits payroll for processing" do
      result = service.submit_payroll(payroll_id: "pay-1")
      expect(result["processed"]).to be true
    end
  end

  describe "#create_off_cycle_payroll" do
    before do
      stub_request(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
        .to_return(status: 201, body: { "payroll_id" => "pay-off-1" }.to_json)
    end

    it "creates an off-cycle payroll" do
      result = service.create_off_cycle_payroll(
        off_cycle_reason: "Bonus",
        start_date: "2026-03-01",
        end_date: "2026-03-15",
        check_date: "2026-03-20",
      )
      expect(result["payroll_id"]).to eq("pay-off-1")
    end
  end

  describe "#list_payrolls when result is not an array" do
    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
        .to_return(status: 200, body: { "error" => "unexpected" }.to_json)
    end

    it "returns empty array" do
      result = service.list_payrolls
      expect(result).to eq([])
    end
  end

  describe "#unprocessed_payrolls" do
    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls?processed=false")
        .to_return(status: 200, body: [{ "payroll_id" => "unp-1" }].to_json)
    end

    it "lists unprocessed payrolls" do
      result = service.unprocessed_payrolls
      expect(result.first["payroll_id"]).to eq("unp-1")
    end
  end

  describe "#processed_payrolls" do
    before do
      stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls?processed=true")
        .to_return(status: 200, body: [{ "payroll_id" => "proc-1" }].to_json)
    end

    it "lists processed payrolls" do
      result = service.processed_payrolls
      expect(result.first["payroll_id"]).to eq("proc-1")
    end
  end
end
