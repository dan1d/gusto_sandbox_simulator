# frozen_string_literal: true

FactoryBot.define do
  factory :business_type, class: 'GustoSandboxSimulator::Models::BusinessType' do
    key { 'restaurant' }
    name { 'Restaurant' }
    industry { 'food' }
    payroll_profile do
      {
        'pay_frequency' => 'bi_weekly',
        'typical_employee_count' => 14,
        'departments' => ['Kitchen', 'Front of House', 'Bar', 'Management']
      }
    end

    trait :restaurant do
      key { 'restaurant' }
      name { 'Restaurant' }
      industry { 'food' }
    end
  end
end
