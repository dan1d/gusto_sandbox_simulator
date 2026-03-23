# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    class Employee < Record
      belongs_to :business_type

      validates :first_name, presence: true
      validates :last_name, presence: true
      validates :role, presence: true
      validates :department, presence: true
      validates :compensation_type, presence: true, inclusion: { in: %w[hourly salary] }
      validates :rate_cents, presence: true, numericality: { greater_than: 0 }

      scope :hourly, -> { where(compensation_type: "hourly") }
      scope :salaried, -> { where(compensation_type: "salary") }
      scope :active, -> { where(active: true) }

      def rate_dollars
        rate_cents / 100.0
      end

      def annual_salary
        return rate_cents / 100.0 if compensation_type == "salary"

        # Estimate annual from hourly: rate * 2080 hours/year
        (rate_cents / 100.0) * 2080
      end
    end
  end
end
