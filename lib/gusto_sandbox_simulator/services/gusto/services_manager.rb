# frozen_string_literal: true

module GustoSandboxSimulator
  module Services
    module Gusto
      # Central manager for all Gusto services.
      # Provides thread-safe, lazy-loaded access to all service classes.
      class ServicesManager
        attr_reader :config

        def initialize(config: nil)
          @config = config || GustoSandboxSimulator.configuration
          @mutex = Mutex.new
        end

        def company
          thread_safe_memoize(:@company) { CompanyService.new(config: config) }
        end

        def employee
          thread_safe_memoize(:@employee) { EmployeeService.new(config: config) }
        end

        def payroll
          thread_safe_memoize(:@payroll) { PayrollService.new(config: config) }
        end

        def clear_services
          @mutex.synchronize do
            instance_variables.each do |var|
              next if %i[@config @mutex].include?(var)

              instance_variable_set(var, nil)
            end
          end
        end

        private

        def thread_safe_memoize(ivar_name)
          value = instance_variable_get(ivar_name)
          return value if value

          @mutex.synchronize do
            value = instance_variable_get(ivar_name)
            return value if value

            value = yield
            instance_variable_set(ivar_name, value)
            value
          end
        end
      end
    end
  end
end
