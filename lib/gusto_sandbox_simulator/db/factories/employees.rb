# frozen_string_literal: true

FactoryBot.define do
  factory :employee, class: 'GustoSandboxSimulator::Models::Employee' do
    association :business_type
    first_name { 'John' }
    last_name { 'Doe' }
    role { 'Line Cook' }
    department { 'Kitchen' }
    compensation_type { 'hourly' }
    rate_cents { 1_700 }
    active { true }

    # Kitchen staff
    trait :head_chef do
      first_name { 'Maria' }
      last_name { 'Rodriguez' }
      role { 'Head Chef' }
      department { 'Kitchen' }
      compensation_type { 'salary' }
      rate_cents { 5_500_000 }
    end

    trait :sous_chef do
      first_name { 'James' }
      last_name { 'Chen' }
      role { 'Sous Chef' }
      department { 'Kitchen' }
      compensation_type { 'salary' }
      rate_cents { 4_500_000 }
    end

    trait :line_cook_1 do
      first_name { 'David' }
      last_name { 'Kim' }
      role { 'Line Cook' }
      department { 'Kitchen' }
      compensation_type { 'hourly' }
      rate_cents { 1_800 }
    end

    trait :line_cook_2 do
      first_name { 'Sarah' }
      last_name { 'Johnson' }
      role { 'Line Cook' }
      department { 'Kitchen' }
      compensation_type { 'hourly' }
      rate_cents { 1_700 }
    end

    trait :prep_cook do
      first_name { 'Miguel' }
      last_name { 'Torres' }
      role { 'Prep Cook' }
      department { 'Kitchen' }
      compensation_type { 'hourly' }
      rate_cents { 1_500 }
    end

    trait :dishwasher do
      first_name { 'Omar' }
      last_name { 'Hassan' }
      role { 'Dishwasher' }
      department { 'Kitchen' }
      compensation_type { 'hourly' }
      rate_cents { 1_400 }
    end

    # Management
    trait :general_manager do
      first_name { 'Jessica' }
      last_name { 'Williams' }
      role { 'General Manager' }
      department { 'Management' }
      compensation_type { 'salary' }
      rate_cents { 5_000_000 }
    end

    # Front of House
    trait :server_1 do
      first_name { 'Emily' }
      last_name { 'Davis' }
      role { 'Server' }
      department { 'Front of House' }
      compensation_type { 'hourly' }
      rate_cents { 550 }
    end

    trait :server_2 do
      first_name { 'Brandon' }
      last_name { 'Lee' }
      role { 'Server' }
      department { 'Front of House' }
      compensation_type { 'hourly' }
      rate_cents { 550 }
    end

    trait :server_3 do
      first_name { 'Ashley' }
      last_name { 'Martinez' }
      role { 'Server' }
      department { 'Front of House' }
      compensation_type { 'hourly' }
      rate_cents { 550 }
    end

    trait :host do
      first_name { 'Sophia' }
      last_name { 'Anderson' }
      role { 'Host' }
      department { 'Front of House' }
      compensation_type { 'hourly' }
      rate_cents { 1_400 }
    end

    trait :busser do
      first_name { 'Marcus' }
      last_name { 'Wilson' }
      role { 'Busser' }
      department { 'Front of House' }
      compensation_type { 'hourly' }
      rate_cents { 1_200 }
    end

    # Bar
    trait :bartender_1 do
      first_name { 'Tyler' }
      last_name { 'Brown' }
      role { 'Bartender' }
      department { 'Bar' }
      compensation_type { 'hourly' }
      rate_cents { 700 }
    end

    trait :bartender_2 do
      first_name { 'Nicole' }
      last_name { 'Taylor' }
      role { 'Bartender' }
      department { 'Bar' }
      compensation_type { 'hourly' }
      rate_cents { 700 }
    end
  end
end
