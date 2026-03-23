# frozen_string_literal: true

module GustoSandboxSimulator
  module Services
    module Gusto
      # Service for Gusto company operations
      class CompanyService < BaseService
        # Fetch company details
        #
        # @param company_uuid [String] Gusto company UUID (defaults to configured)
        # @return [Hash] Company details
        def get_company(company_uuid: nil)
          uuid = company_uuid || config.company_uuid
          request(:get, "companies/#{uuid}", resource_type: 'Company', resource_id: uuid)
        end

        # List all companies accessible by the current token
        #
        # @return [Array<Hash>] List of companies
        def list_companies
          # Token info endpoint returns the resource (company) associated with the token
          request(:get, 'token_info', resource_type: 'TokenInfo')
        end
      end
    end
  end
end
