# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Generators::EntityGenerator do
  subject(:generator) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }

  describe "#setup_all" do
    context "when no employees exist in Gusto" do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: [].to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "new-emp" }.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "creates all 14 employees" do
        result = generator.setup_all
        expect(result[:created]).to eq(14)
        expect(result[:found]).to eq(0)
        expect(result[:total]).to eq(14)
      end
    end

    context "when some employees already exist" do
      let(:existing_employees) do
        [
          { "first_name" => "Maria", "last_name" => "Rodriguez" },
          { "first_name" => "James", "last_name" => "Chen" },
        ]
      end

      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: existing_employees.to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "new-emp" }.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "skips existing employees and creates new ones" do
        result = generator.setup_all
        expect(result[:created]).to eq(12)
        expect(result[:found]).to eq(2)
        expect(result[:total]).to eq(14)
      end
    end

    context "when all employees exist" do
      let(:existing_employees) do
        described_class::RESTAURANT_EMPLOYEES.map do |emp|
          { "first_name" => emp[:first_name], "last_name" => emp[:last_name] }
        end
      end

      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: existing_employees.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "finds all employees without creating any" do
        result = generator.setup_all
        expect(result[:created]).to eq(0)
        expect(result[:found]).to eq(14)
      end
    end

    context "when API creation fails for an employee" do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: [].to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 422, body: { "message" => "Validation failed" }.to_json)

        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "logs warnings but continues with remaining employees" do
        result = generator.setup_all
        expect(result[:total]).to eq(14)
      end
    end

    context "when database is connected", :db do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: [].to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "new-emp" }.to_json)

        create(:business_type, key: "restaurant")
      end

      it "persists employees locally" do
        expect { generator.setup_all }
          .to change(GustoSandboxSimulator::Models::Employee, :count).by(14)
      end
    end

    context "when database persist fails", :db do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: [].to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "new-emp" }.to_json)

        bt = create(:business_type, key: "restaurant")
        allow(GustoSandboxSimulator::Models::Employee).to receive(:find_or_create_by!)
          .and_raise(StandardError, "DB write error")
      end

      it "continues without raising" do
        expect { generator.setup_all }.not_to raise_error
      end
    end

    context "when database is connected but no matching business type", :db do
      before do
        stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 200, body: [].to_json)

        stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
          .to_return(status: 201, body: { "uuid" => "new-emp" }.to_json)
      end

      it "does not persist employees without a matching business type" do
        expect { generator.setup_all }
          .not_to change(GustoSandboxSimulator::Models::Employee, :count)
      end
    end
  end

  describe "#delete_all" do
    context "when database is not connected" do
      before do
        allow(GustoSandboxSimulator::Database).to receive(:connected?).and_return(false)
      end

      it "does nothing" do
        expect(GustoSandboxSimulator::Models::Employee).not_to receive(:delete_all)
        generator.delete_all
      end
    end

    context "when database is connected", :db do
      before do
        bt = create(:business_type, key: "del_test")
        create(:employee, business_type: bt)
      end

      it "deletes all employee records" do
        expect { generator.delete_all }
          .to change(GustoSandboxSimulator::Models::Employee, :count).to(0)
      end
    end
  end
end
