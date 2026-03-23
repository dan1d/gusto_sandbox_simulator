# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    class PayrollRun < Record
      validates :gusto_company_uuid, presence: true
      validates :pay_period_start, presence: true
      validates :pay_period_end, presence: true
      validates :check_date, presence: true
      validates :gross_pay_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
      validates :net_pay_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
      validates :employee_taxes_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
      validates :employer_taxes_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
      validates :benefits_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }
      validates :employee_count, presence: true, numericality: { greater_than: 0 }

      validates :gusto_payroll_id, uniqueness: true, allow_nil: true

      scope :processed, -> { where(status: 'processed') }
      scope :for_company, ->(uuid) { where(gusto_company_uuid: uuid) }

      def gross_pay
        gross_pay_cents / 100.0
      end

      def net_pay
        net_pay_cents / 100.0
      end

      def total_cost_cents
        gross_pay_cents + employer_taxes_cents + benefits_cents
      end
    end
  end
end
