# frozen_string_literal: true

module GustoSandboxSimulator
  module Services
    module Gusto
      # Service for managing employees in Gusto sandbox
      class EmployeeService < BaseService
        # List all employees for a company
        #
        # @param company_uuid [String] Gusto company UUID
        # @return [Array<Hash>] List of employees
        def list_employees(company_uuid: nil)
          uuid = company_uuid || config.company_uuid
          result = request(:get, "companies/#{uuid}/employees", resource_type: "Employee")
          result.is_a?(Array) ? result : []
        end

        # Get a specific employee
        #
        # @param employee_uuid [String] Gusto employee UUID
        # @return [Hash] Employee details
        def get_employee(employee_uuid:)
          request(:get, "employees/#{employee_uuid}", resource_type: "Employee", resource_id: employee_uuid)
        end

        # Create a new employee in Gusto
        #
        # @param company_uuid [String] Gusto company UUID
        # @param first_name [String] Employee first name
        # @param last_name [String] Employee last name
        # @param email [String, nil] Employee email
        # @param date_of_birth [String, nil] YYYY-MM-DD
        # @return [Hash] Created employee
        def create_employee(company_uuid: nil, first_name:, last_name:, email: nil, date_of_birth: nil)
          uuid = company_uuid || config.company_uuid
          payload = {
            first_name: first_name,
            last_name: last_name,
          }
          payload[:email] = email if email
          payload[:date_of_birth] = date_of_birth if date_of_birth

          request(:post, "companies/#{uuid}/employees", payload: payload,
                                                        resource_type: "Employee")
        end

        # Count employees
        #
        # @param company_uuid [String] Gusto company UUID
        # @return [Integer] Number of employees
        def employee_count(company_uuid: nil)
          list_employees(company_uuid: company_uuid).size
        end
      end
    end
  end
end
