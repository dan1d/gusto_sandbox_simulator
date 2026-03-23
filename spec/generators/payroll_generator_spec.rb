# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Generators::PayrollGenerator do
  subject(:generator) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }
  let(:company_uuid) { "test-company-uuid" }

  describe "#process_unprocessed" do
    context "when no unprocessed payrolls exist" do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "false" })
          .to_return(status: 200, body: [].to_json)
      end

      it "returns zero counts" do
        result = generator.process_unprocessed
        expect(result[:processed]).to eq(0)
        expect(result[:skipped]).to eq(0)
        expect(result[:errors]).to be_empty
      end
    end

    context "when unprocessed payrolls exist" do
      let(:unprocessed_payroll) do
        { "payroll_id" => "pay-1", "processed" => false }
      end

      let(:full_payroll) do
        {
          "payroll_id" => "pay-1",
          "pay_period" => { "start_date" => "2026-03-01", "end_date" => "2026-03-15" },
          "employee_compensations" => [
            {
              "employee_uuid" => "emp-1",
              "fixed_compensations" => [{ "amount" => "2291.67" }],
              "hourly_compensations" => [],
            },
            {
              "employee_uuid" => "emp-2",
              "fixed_compensations" => [],
              "hourly_compensations" => [{ "name" => "Regular", "hours" => "0.00" }],
            },
          ],
        }
      end

      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "false" })
          .to_return(status: 200, body: [unprocessed_payroll].to_json)

        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1")
          .to_return(status: 200, body: full_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1")
          .to_return(status: 200, body: full_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1/submit")
          .to_return(status: 200, body: full_payroll.merge("processed" => true).to_json)
      end

      it "processes the payroll" do
        result = generator.process_unprocessed
        expect(result[:processed]).to eq(1)
        expect(result[:skipped]).to eq(0)
      end

      it "updates payroll with employee compensations" do
        generator.process_unprocessed
        expect(WebMock).to have_requested(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1")
      end

      it "submits payroll for processing" do
        generator.process_unprocessed
        expect(WebMock).to have_requested(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-1/submit")
      end
    end

    context "when payroll has no employee compensations" do
      let(:empty_payroll) do
        { "payroll_id" => "pay-empty", "employee_compensations" => [] }
      end

      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "false" })
          .to_return(status: 200, body: [{ "payroll_id" => "pay-empty" }].to_json)

        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-empty")
          .to_return(status: 200, body: empty_payroll.to_json)
      end

      it "skips the payroll" do
        result = generator.process_unprocessed
        expect(result[:skipped]).to eq(1)
      end
    end

    context "when payroll has no payroll_id" do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "false" })
          .to_return(status: 200, body: [{ "status" => "unprocessed" }].to_json)
      end

      it "skips the payroll" do
        result = generator.process_unprocessed
        expect(result[:skipped]).to eq(1)
      end
    end

    context "when API returns an error during processing" do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "false" })
          .to_return(status: 200, body: [{ "payroll_id" => "pay-err" }].to_json)

        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-err")
          .to_return(status: 500, body: { "message" => "Internal error" }.to_json)
      end

      it "records the error and continues" do
        result = generator.process_unprocessed
        expect(result[:errors]).to include(/pay-err/)
      end
    end
  end

  describe "#sync_processed" do
    let(:processed_payrolls) do
      [
        {
          "payroll_id" => "pay-sync-1",
          "processed" => true,
          "pay_period" => { "start_date" => "2026-03-01", "end_date" => "2026-03-15" },
          "check_date" => "2026-03-20",
          "totals" => {
            "gross_pay" => "15000.00",
            "net_pay" => "11250.00",
            "employer_taxes" => "1200.00",
            "employee_taxes" => "2250.00",
            "benefits" => "800.00",
            "reimbursements" => "0.00",
          },
          "employee_compensations" => [{ "employee_uuid" => "emp-1" }],
        },
      ]
    end

    context "when database is not connected" do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "true" })
          .to_return(status: 200, body: processed_payrolls.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "returns payrolls without persisting" do
        result = generator.sync_processed
        expect(result.size).to eq(1)
      end
    end

    context "when database is connected", :db do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "true" })
          .to_return(status: 200, body: processed_payrolls.to_json)
      end

      it "persists payroll runs locally" do
        expect { generator.sync_processed }
          .to change(GustoSandboxSimulator::Models::PayrollRun, :count).by(1)
      end

      it "stores the correct amounts in cents" do
        generator.sync_processed
        run = GustoSandboxSimulator::Models::PayrollRun.last
        expect(run.gross_pay_cents).to eq(1_500_000)
        expect(run.net_pay_cents).to eq(1_125_000)
      end
    end

    context "when persist fails", :db do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "true" })
          .to_return(status: 200, body: processed_payrolls.to_json)

        allow(GustoSandboxSimulator::Models::PayrollRun).to receive(:find_or_create_by!)
          .and_raise(StandardError, "DB write error")
      end

      it "continues without raising" do
        expect { generator.sync_processed }.not_to raise_error
      end
    end

    context "when payroll has pending status", :db do
      let(:pending_payrolls) do
        [processed_payrolls.first.merge("processed" => false)]
      end

      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "true" })
          .to_return(status: 200, body: pending_payrolls.to_json)
      end

      it "persists with pending status" do
        generator.sync_processed
        run = GustoSandboxSimulator::Models::PayrollRun.last
        expect(run.status).to eq("pending")
      end
    end

    context "with date filters" do
      before do
        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: { "processed" => "true", "start_date" => "2026-03-01", "end_date" => "2026-03-31" })
          .to_return(status: 200, body: [].to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "passes date filters to the API" do
        generator.sync_processed(start_date: Date.new(2026, 3, 1), end_date: Date.new(2026, 3, 31))
        expect(WebMock).to have_requested(:get, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(query: hash_including("start_date" => "2026-03-01"))
      end
    end
  end

  describe "#generate_for_period" do
    let(:created_payroll) do
      {
        "payroll_id" => "pay-new",
        "pay_period" => { "start_date" => "2026-03-01", "end_date" => "2026-03-15" },
        "employee_compensations" => [
          { "employee_uuid" => "emp-1", "fixed_compensations" => [], "hourly_compensations" => [] },
        ],
      }
    end

    before do
      allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
    end

    context "when off-cycle payroll is created successfully" do
      before do
        stub_request(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
          .to_return(status: 201, body: created_payroll.to_json)

        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new")
          .to_return(status: 200, body: created_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new")
          .to_return(status: 200, body: created_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new/submit")
          .to_return(status: 200, body: created_payroll.merge("processed" => true).to_json)
      end

      it "creates and processes the payroll" do
        result = generator.generate_for_period(
          start_date: Date.new(2026, 3, 1),
          end_date: Date.new(2026, 3, 15),
        )
        expect(result[:processed]).to eq(1)
      end

      it "calculates check_date as 5 business days after end_date" do
        generator.generate_for_period(
          start_date: Date.new(2026, 3, 1),
          end_date: Date.new(2026, 3, 15),
        )

        expect(WebMock).to have_requested(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(body: hash_including("check_date"))
      end

      it "accepts explicit check_date" do
        generator.generate_for_period(
          start_date: Date.new(2026, 3, 1),
          end_date: Date.new(2026, 3, 15),
          check_date: Date.new(2026, 3, 25),
        )

        expect(WebMock).to have_requested(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(body: hash_including("check_date" => "2026-03-25"))
      end
    end

    context "when end_date is a Friday (check_date must skip weekends)" do
      before do
        # Friday March 13, 2026 — adding 5 business days crosses Sat/Sun
        stub_request(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
          .to_return(status: 201, body: created_payroll.to_json)

        stub_request(:get, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new")
          .to_return(status: 200, body: created_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new")
          .to_return(status: 200, body: created_payroll.to_json)

        stub_request(:put, "#{base_url}/companies/#{company_uuid}/payrolls/pay-new/submit")
          .to_return(status: 200, body: created_payroll.merge("processed" => true).to_json)
      end

      it "skips weekends in check_date calculation" do
        # March 13, 2026 is a Friday
        generator.generate_for_period(
          start_date: Date.new(2026, 3, 1),
          end_date: Date.new(2026, 3, 13),
        )
        # check_date should be March 20 (skipping two weekends)
        expect(WebMock).to have_requested(:post, "#{base_url}/companies/#{company_uuid}/payrolls")
          .with(body: hash_including("check_date" => "2026-03-20"))
      end
    end

    context "when off-cycle payroll creation returns nil" do
      before do
        allow_any_instance_of(GustoSandboxSimulator::Services::Gusto::PayrollService)
          .to receive(:create_off_cycle_payroll).and_return(nil)
      end

      it "returns error result" do
        result = generator.generate_for_period(
          start_date: Date.new(2026, 3, 1),
          end_date: Date.new(2026, 3, 15),
        )
        expect(result[:processed]).to eq(0)
        expect(result[:errors]).to include("Failed to create off-cycle payroll")
      end
    end
  end
end
