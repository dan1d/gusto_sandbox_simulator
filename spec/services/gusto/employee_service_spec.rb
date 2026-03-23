# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Services::Gusto::EmployeeService do
  subject(:service) { described_class.new }

  let(:base_url) { "https://api.gusto-demo.com/v1" }

  describe "#list_employees" do
    let(:employees_response) do
      [
        { "uuid" => "emp-1", "first_name" => "Maria", "last_name" => "Rodriguez" },
        { "uuid" => "emp-2", "first_name" => "James", "last_name" => "Chen" },
      ]
    end

    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
        .to_return(status: 200, body: employees_response.to_json)
    end

    it "returns array of employees" do
      result = service.list_employees
      expect(result).to be_an(Array)
      expect(result.size).to eq(2)
      expect(result.first["first_name"]).to eq("Maria")
    end
  end

  describe "#get_employee" do
    before do
      stub_request(:get, "#{base_url}/employees/emp-1")
        .to_return(status: 200, body: { "uuid" => "emp-1", "first_name" => "Maria" }.to_json)
    end

    it "returns employee details" do
      result = service.get_employee(employee_uuid: "emp-1")
      expect(result["uuid"]).to eq("emp-1")
    end
  end

  describe "#list_employees with explicit company_uuid" do
    before do
      stub_request(:get, "#{base_url}/companies/custom-uuid/employees")
        .to_return(status: 200, body: [{ "uuid" => "emp-1" }].to_json)
    end

    it "uses the provided company_uuid" do
      result = service.list_employees(company_uuid: "custom-uuid")
      expect(result.size).to eq(1)
    end
  end

  describe "#list_employees when result is not an array" do
    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
        .to_return(status: 200, body: { "error" => "unexpected" }.to_json)
    end

    it "returns empty array" do
      result = service.list_employees
      expect(result).to eq([])
    end
  end

  describe "#create_employee" do
    before do
      stub_request(:post, "#{base_url}/companies/test-company-uuid/employees")
        .to_return(status: 201, body: { "uuid" => "emp-new", "first_name" => "New" }.to_json)
    end

    it "creates an employee" do
      result = service.create_employee(first_name: "New", last_name: "Employee")
      expect(result["uuid"]).to eq("emp-new")
    end

    it "includes email when provided" do
      service.create_employee(first_name: "New", last_name: "Employee", email: "new@test.com")
      expect(WebMock).to have_requested(:post, "#{base_url}/companies/test-company-uuid/employees")
        .with(body: hash_including("email" => "new@test.com"))
    end

    it "includes date_of_birth when provided" do
      service.create_employee(first_name: "New", last_name: "Employee", date_of_birth: "1990-01-01")
      expect(WebMock).to have_requested(:post, "#{base_url}/companies/test-company-uuid/employees")
        .with(body: hash_including("date_of_birth" => "1990-01-01"))
    end
  end

  describe "#employee_count" do
    before do
      stub_request(:get, "#{base_url}/companies/test-company-uuid/employees")
        .to_return(status: 200, body: [{ "uuid" => "1" }, { "uuid" => "2" }].to_json)
    end

    it "returns the count" do
      expect(service.employee_count).to eq(2)
    end
  end
end
