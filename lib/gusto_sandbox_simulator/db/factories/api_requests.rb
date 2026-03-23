# frozen_string_literal: true

FactoryBot.define do
  factory :api_request, class: 'GustoSandboxSimulator::Models::ApiRequest' do
    http_method { 'GET' }
    url { 'https://api.gusto-demo.com/v1/companies/test-uuid/payrolls' }
    request_payload { {} }
    response_payload { {} }
    response_status { 200 }
    duration_ms { 150 }
    gusto_company_uuid { 'test-company-uuid' }
  end
end
