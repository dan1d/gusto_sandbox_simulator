# frozen_string_literal: true

module GustoSandboxSimulator
  module Services
    module Gusto
      # Service for managing payrolls in Gusto sandbox
      class PayrollService < BaseService
        # List payrolls for a company
        #
        # @param company_uuid [String] Gusto company UUID
        # @param start_date [String, Date] Start date filter (YYYY-MM-DD)
        # @param end_date [String, Date] End date filter (YYYY-MM-DD)
        # @param processed [Boolean] Filter by processed status
        # @return [Array<Hash>] List of payroll runs
        def list_payrolls(company_uuid: nil, start_date: nil, end_date: nil, processed: nil)
          uuid = company_uuid || config.company_uuid
          params = {}
          params[:start_date] = start_date.to_s if start_date
          params[:end_date] = end_date.to_s if end_date
          params[:processed] = processed unless processed.nil?

          result = request(:get, "companies/#{uuid}/payrolls",
                           params: params.empty? ? nil : params,
                           resource_type: "Payroll")
          result.is_a?(Array) ? result : []
        end

        # Get a specific payroll run
        #
        # @param company_uuid [String] Gusto company UUID
        # @param payroll_id [String] Gusto payroll UUID
        # @return [Hash] Payroll details with employee compensations
        def get_payroll(company_uuid: nil, payroll_id:)
          uuid = company_uuid || config.company_uuid
          request(:get, "companies/#{uuid}/payrolls/#{payroll_id}",
                  resource_type: "Payroll", resource_id: payroll_id)
        end

        # Update payroll with employee compensations
        #
        # @param company_uuid [String] Gusto company UUID
        # @param payroll_id [String] Gusto payroll UUID
        # @param employee_compensations [Array<Hash>] Compensation data per employee
        # @return [Hash] Updated payroll
        def update_payroll(company_uuid: nil, payroll_id:, employee_compensations:)
          uuid = company_uuid || config.company_uuid
          payload = { employee_compensations: employee_compensations }

          request(:put, "companies/#{uuid}/payrolls/#{payroll_id}",
                  payload: payload,
                  resource_type: "Payroll", resource_id: payroll_id)
        end

        # Submit payroll for processing
        #
        # @param company_uuid [String] Gusto company UUID
        # @param payroll_id [String] Gusto payroll UUID
        # @return [Hash] Submitted payroll
        def submit_payroll(company_uuid: nil, payroll_id:)
          uuid = company_uuid || config.company_uuid
          request(:put, "companies/#{uuid}/payrolls/#{payroll_id}/submit",
                  resource_type: "Payroll", resource_id: payroll_id)
        end

        # Create an off-cycle payroll
        #
        # @param company_uuid [String] Gusto company UUID
        # @param off_cycle_reason [String] Reason for off-cycle (e.g., "Bonus", "Correction")
        # @param start_date [String] Pay period start
        # @param end_date [String] Pay period end
        # @param check_date [String] Check date
        # @return [Hash] Created payroll
        def create_off_cycle_payroll(company_uuid: nil, off_cycle_reason:, start_date:, end_date:, check_date:)
          uuid = company_uuid || config.company_uuid
          payload = {
            off_cycle: true,
            off_cycle_reason: off_cycle_reason,
            start_date: start_date.to_s,
            end_date: end_date.to_s,
            check_date: check_date.to_s,
          }

          request(:post, "companies/#{uuid}/payrolls",
                  payload: payload,
                  resource_type: "Payroll")
        end

        # List unprocessed payrolls that need compensation data
        #
        # @param company_uuid [String] Gusto company UUID
        # @return [Array<Hash>] Unprocessed payrolls
        def unprocessed_payrolls(company_uuid: nil)
          list_payrolls(company_uuid: company_uuid, processed: false)
        end

        # List processed payrolls
        #
        # @param company_uuid [String] Gusto company UUID
        # @param start_date [String, Date] Start date filter
        # @param end_date [String, Date] End date filter
        # @return [Array<Hash>] Processed payrolls
        def processed_payrolls(company_uuid: nil, start_date: nil, end_date: nil)
          list_payrolls(company_uuid: company_uuid, start_date: start_date,
                        end_date: end_date, processed: true)
        end
      end
    end
  end
end
