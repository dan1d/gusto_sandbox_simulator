# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    class DailySummary < Record
      validates :gusto_company_uuid, presence: true
      validates :business_date, presence: true
      validates :gusto_company_uuid, uniqueness: { scope: :business_date }

      scope :for_company, ->(uuid) { where(gusto_company_uuid: uuid) }
      scope :on_date, ->(date) { where(business_date: date) }
    end
  end
end
