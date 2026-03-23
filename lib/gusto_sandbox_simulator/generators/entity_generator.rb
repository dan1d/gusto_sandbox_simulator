# frozen_string_literal: true

module GustoSandboxSimulator
  module Generators
    # Creates employees in the Gusto sandbox company.
    # Idempotent — matches existing employees by name before creating.
    class EntityGenerator
      attr_reader :services, :config, :logger

      # Default restaurant employee roster
      RESTAURANT_EMPLOYEES = [
        { first_name: "Maria", last_name: "Rodriguez", role: "Head Chef", department: "Kitchen",
          compensation_type: "salary", rate_cents: 5_500_000 },
        { first_name: "James", last_name: "Chen", role: "Sous Chef", department: "Kitchen",
          compensation_type: "salary", rate_cents: 4_500_000 },
        { first_name: "David", last_name: "Kim", role: "Line Cook", department: "Kitchen",
          compensation_type: "hourly", rate_cents: 1_800 },
        { first_name: "Sarah", last_name: "Johnson", role: "Line Cook", department: "Kitchen",
          compensation_type: "hourly", rate_cents: 1_700 },
        { first_name: "Miguel", last_name: "Torres", role: "Prep Cook", department: "Kitchen",
          compensation_type: "hourly", rate_cents: 1_500 },
        { first_name: "Omar", last_name: "Hassan", role: "Dishwasher", department: "Kitchen",
          compensation_type: "hourly", rate_cents: 1_400 },
        { first_name: "Jessica", last_name: "Williams", role: "General Manager", department: "Management",
          compensation_type: "salary", rate_cents: 5_000_000 },
        { first_name: "Emily", last_name: "Davis", role: "Server", department: "Front of House",
          compensation_type: "hourly", rate_cents: 550 },
        { first_name: "Brandon", last_name: "Lee", role: "Server", department: "Front of House",
          compensation_type: "hourly", rate_cents: 550 },
        { first_name: "Ashley", last_name: "Martinez", role: "Server", department: "Front of House",
          compensation_type: "hourly", rate_cents: 550 },
        { first_name: "Tyler", last_name: "Brown", role: "Bartender", department: "Bar",
          compensation_type: "hourly", rate_cents: 700 },
        { first_name: "Nicole", last_name: "Taylor", role: "Bartender", department: "Bar",
          compensation_type: "hourly", rate_cents: 700 },
        { first_name: "Sophia", last_name: "Anderson", role: "Host", department: "Front of House",
          compensation_type: "hourly", rate_cents: 1_400 },
        { first_name: "Marcus", last_name: "Wilson", role: "Busser", department: "Front of House",
          compensation_type: "hourly", rate_cents: 1_200 },
      ].freeze

      def initialize(config: nil)
        @config = config || GustoSandboxSimulator.configuration
        @services = Services::Gusto::ServicesManager.new(config: @config)
        @logger = @config.logger
      end

      # Create all employees in Gusto sandbox. Idempotent.
      #
      # @return [Hash] Summary { created: N, found: N, total: N }
      def setup_all
        logger.info "Setting up employees for company #{config.company_uuid}..."

        existing = services.employee.list_employees
        existing_names = existing.map { |e| "#{e["first_name"]} #{e["last_name"]}".downcase }.to_set

        created = 0
        found = 0

        RESTAURANT_EMPLOYEES.each do |emp|
          full_name = "#{emp[:first_name]} #{emp[:last_name]}".downcase

          if existing_names.include?(full_name)
            logger.debug "Employee already exists: #{emp[:first_name]} #{emp[:last_name]}"
            found += 1
          else
            create_employee(emp)
            created += 1
          end

          # Persist to local DB if connected
          persist_employee(emp) if Database.connected?
        end

        summary = { created: created, found: found, total: RESTAURANT_EMPLOYEES.size }
        logger.info "Employee setup complete: #{summary}"
        summary
      end

      # Delete all locally tracked employees (does not remove from Gusto)
      def delete_all
        return unless Database.connected?

        Models::Employee.delete_all
        logger.info "All local employee records deleted"
      end

      private

      def create_employee(emp)
        logger.info "Creating employee: #{emp[:first_name]} #{emp[:last_name]} (#{emp[:role]})"

        services.employee.create_employee(
          first_name: emp[:first_name],
          last_name: emp[:last_name],
        )
      rescue ApiError => e
        logger.warn "Failed to create #{emp[:first_name]} #{emp[:last_name]}: #{e.message}"
      end

      def persist_employee(emp)
        bt = Models::BusinessType.find_by(key: config.business_type.to_s)
        return unless bt

        Models::Employee.find_or_create_by!(
          first_name: emp[:first_name],
          last_name: emp[:last_name],
          business_type: bt,
        ) do |record|
          record.role = emp[:role]
          record.department = emp[:department]
          record.compensation_type = emp[:compensation_type]
          record.rate_cents = emp[:rate_cents]
        end
      rescue StandardError => e
        logger.debug "Failed to persist employee locally: #{e.message}"
      end
    end
  end
end
