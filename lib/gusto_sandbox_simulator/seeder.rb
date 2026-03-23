# frozen_string_literal: true

require "factory_bot"

module GustoSandboxSimulator
  # Seeds the database with realistic restaurant employee data using FactoryBot.
  #
  # Idempotent — safe to run multiple times without creating duplicates.
  class Seeder
    SEED_MAP = {
      restaurant: {
        departments: %i[kitchen front_of_house bar management],
        employees: %i[
          head_chef sous_chef line_cook_1 line_cook_2 prep_cook dishwasher
          general_manager server_1 server_2 server_3 bartender_1 bartender_2
          host busser
        ],
      },
    }.freeze

    TOTAL_BUSINESS_TYPES = SEED_MAP.size
    TOTAL_EMPLOYEES = SEED_MAP.values.sum { |v| v[:employees].size }

    def self.seed!(business_type: nil)
      new.seed!(business_type: business_type)
    end

    def seed!(business_type: nil)
      types_to_seed = resolve_types(business_type)

      counts = { business_types: 0, employees: 0, created: 0, found: 0 }

      ActiveRecord::Base.transaction do
        types_to_seed.each do |bt_trait, data|
          bt, was_new = seed_business_type(bt_trait)
          counts[:business_types] += 1
          was_new ? counts[:created] += 1 : counts[:found] += 1

          data[:employees].each do |emp_trait|
            _, was_new = seed_employee(emp_trait, bt)
            counts[:employees] += 1
            was_new ? counts[:created] += 1 : counts[:found] += 1
          end
        end
      end

      GustoSandboxSimulator.logger.info(
        "Seeding complete: #{counts[:business_types]} business types, " \
        "#{counts[:employees]} employees " \
        "(#{counts[:created]} created, #{counts[:found]} found)",
      )

      counts
    end

    private

    def resolve_types(business_type)
      return SEED_MAP if business_type.nil?

      key = business_type.to_sym
      unless SEED_MAP.key?(key)
        raise ArgumentError,
              "Unknown business type: #{key}. Valid types: #{SEED_MAP.keys.join(", ")}"
      end

      { key => SEED_MAP[key] }
    end

    def seed_business_type(trait)
      attrs = FactoryBot.attributes_for(:business_type, trait)
      record = Models::BusinessType.find_or_create_by!(key: attrs[:key]) do |bt|
        bt.assign_attributes(attrs)
      end
      [record, record.previously_new_record?]
    end

    def seed_employee(trait, business_type)
      attrs = FactoryBot.attributes_for(:employee, trait)
      record = Models::Employee.find_or_create_by!(
        first_name: attrs[:first_name],
        last_name: attrs[:last_name],
        business_type: business_type,
      ) do |emp|
        emp.assign_attributes(attrs.except(:business_type_id))
      end
      [record, record.previously_new_record?]
    end
  end
end
