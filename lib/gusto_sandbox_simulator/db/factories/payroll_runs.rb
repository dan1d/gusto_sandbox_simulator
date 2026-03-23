# frozen_string_literal: true

FactoryBot.define do
  factory :payroll_run, class: 'GustoSandboxSimulator::Models::PayrollRun' do
    gusto_company_uuid { SecureRandom.uuid }
    gusto_payroll_id { SecureRandom.uuid }
    pay_period_start { Date.new(2026, 3, 1) }
    pay_period_end { Date.new(2026, 3, 15) }
    check_date { Date.new(2026, 3, 20) }
    status { 'processed' }
    gross_pay_cents { 1_500_000 }
    net_pay_cents { 1_125_000 }
    employer_taxes_cents { 120_000 }
    employee_taxes_cents { 225_000 }
    benefits_cents { 80_000 }
    reimbursements_cents { 15_000 }
    employee_count { 14 }
    employee_compensations { [] }

    trait :processed do
      status { 'processed' }
    end

    trait :pending do
      status { 'pending' }
    end
  end
end
