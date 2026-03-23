# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    class ApiRequest < Record
      validates :http_method, presence: true
      validates :url, presence: true

      scope :recent, -> { order(created_at: :desc) }
      scope :errors, -> { where.not(error_message: nil) }
      scope :for_company, ->(uuid) { where(gusto_company_uuid: uuid) }
    end
  end
end
