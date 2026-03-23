# frozen_string_literal: true

module GustoSandboxSimulator
  module Generators
    # Generates and processes payroll runs in the Gusto sandbox.
    #
    # Flow:
    # 1. Find unprocessed payrolls for the company
    # 2. Fill in employee compensations with realistic data
    # 3. Submit the payroll for processing
    # 4. Record the result locally
    class PayrollGenerator
      attr_reader :services, :config, :logger

      # Typical restaurant compensation ranges (cents per hour or annual salary in cents)
      HOURLY_RANGES = {
        "Line Cook" => 1_600..1_900,
        "Prep Cook" => 1_400..1_600,
        "Dishwasher" => 1_300..1_500,
        "Server" => 500..600,
        "Bartender" => 650..800,
        "Host" => 1_300..1_500,
        "Busser" => 1_100..1_300,
      }.freeze

      # Standard bi-weekly hours by role
      BIWEEKLY_HOURS = {
        "Head Chef" => 0, # salaried
        "Sous Chef" => 0, # salaried
        "General Manager" => 0, # salaried
        "Line Cook" => 70..85,
        "Prep Cook" => 60..75,
        "Dishwasher" => 55..70,
        "Server" => 50..70,
        "Bartender" => 45..65,
        "Host" => 40..55,
        "Busser" => 35..50,
      }.freeze

      def initialize(config: nil)
        @config = config || GustoSandboxSimulator.configuration
        @services = Services::Gusto::ServicesManager.new(config: @config)
        @logger = @config.logger
      end

      # Process all unprocessed payrolls
      #
      # @return [Hash] Summary { processed: N, skipped: N, errors: [] }
      def process_unprocessed
        unprocessed = services.payroll.unprocessed_payrolls
        logger.info "Found #{unprocessed.size} unprocessed payrolls"

        results = { processed: 0, skipped: 0, errors: [] }

        unprocessed.each do |payroll|
          process_single_payroll(payroll, results)
        end

        logger.info "Payroll processing complete: #{results}"
        results
      end

      # Generate a payroll run for a specific date range.
      # Uses off-cycle payroll if no unprocessed payrolls exist.
      #
      # @param start_date [Date] Pay period start
      # @param end_date [Date] Pay period end
      # @param check_date [Date, nil] Check date (defaults to end_date + 5 business days)
      # @return [Hash] Processing result
      def generate_for_period(start_date:, end_date:, check_date: nil)
        check_date ||= calculate_check_date(end_date)

        logger.info "Generating payroll for #{start_date} to #{end_date} (check: #{check_date})"

        payroll = services.payroll.create_off_cycle_payroll(
          off_cycle_reason: "Bonus",
          start_date: start_date,
          end_date: end_date,
          check_date: check_date,
        )

        if payroll
          results = { processed: 0, skipped: 0, errors: [] }
          process_single_payroll(payroll, results)
          results
        else
          { processed: 0, skipped: 0, errors: ["Failed to create off-cycle payroll"] }
        end
      end

      # List processed payrolls and persist them locally
      #
      # @param start_date [Date, nil] Filter start
      # @param end_date [Date, nil] Filter end
      # @return [Array<Hash>] Processed payrolls
      def sync_processed(start_date: nil, end_date: nil)
        payrolls = services.payroll.processed_payrolls(
          start_date: start_date,
          end_date: end_date,
        )

        logger.info "Found #{payrolls.size} processed payrolls"

        payrolls.each { |p| persist_payroll_run(p) } if Database.connected?

        payrolls
      end

      private

      def process_single_payroll(payroll, results)
        payroll_id = payroll["payroll_id"] || payroll["uuid"]

        unless payroll_id
          results[:skipped] += 1
          return
        end

        # Get full payroll details
        full_payroll = services.payroll.get_payroll(payroll_id: payroll_id)

        # Build employee compensations
        employees = full_payroll["employee_compensations"] || []
        if employees.empty?
          logger.warn "No employees in payroll #{payroll_id}, skipping"
          results[:skipped] += 1
          return
        end

        compensations = build_compensations(employees, full_payroll)

        # Update payroll with compensations
        services.payroll.update_payroll(payroll_id: payroll_id, employee_compensations: compensations)

        # Submit for processing
        services.payroll.submit_payroll(payroll_id: payroll_id)

        results[:processed] += 1
        logger.info "Processed payroll #{payroll_id}"
      rescue ApiError => e
        results[:errors] << "Payroll #{payroll_id}: #{e.message}"
        logger.error "Failed to process payroll #{payroll_id}: #{e.message}"
      end

      def build_compensations(employees, payroll)
        pay_period = payroll["pay_period"] || {}
        start_date = Date.parse(pay_period["start_date"]) rescue Date.today # rubocop:disable Style/RescueModifier
        end_date = Date.parse(pay_period["end_date"]) rescue Date.today # rubocop:disable Style/RescueModifier
        days = (end_date - start_date).to_i + 1

        employees.map do |emp|
          employee_uuid = emp["employee_uuid"] || emp["employee_id"]
          fixed_compensations = emp["fixed_compensations"] || []
          hourly_compensations = emp["hourly_compensations"] || []

          # Generate realistic hours for hourly employees
          hourly_compensations = hourly_compensations.map do |hc|
            hours = generate_hours_for_period(days)
            hc.merge("hours" => format("%.2f", hours))
          end

          {
            "employee_uuid" => employee_uuid,
            "fixed_compensations" => fixed_compensations,
            "hourly_compensations" => hourly_compensations,
          }
        end
      end

      def generate_hours_for_period(days)
        # Approximate realistic hours based on period length
        weekly_hours = rand(25..45)
        weeks = days / 7.0
        (weekly_hours * weeks).round(2)
      end

      def calculate_check_date(end_date)
        # Add 5 business days
        date = end_date
        5.times do
          date += 1
          date += 1 while date.saturday? || date.sunday?
        end
        date
      end

      def persist_payroll_run(payroll)
        return unless Database.connected?

        totals = payroll["totals"] || {}
        period = payroll["pay_period"] || {}
        payroll_id = payroll["payroll_id"] || payroll["uuid"]

        Models::PayrollRun.find_or_create_by!(
          gusto_company_uuid: config.company_uuid,
          pay_period_start: period["start_date"],
          pay_period_end: period["end_date"],
        ) do |run|
          run.gusto_payroll_id = payroll_id
          run.check_date = payroll["check_date"]
          run.status = payroll["processed"] ? "processed" : "pending"
          run.gross_pay_cents = dollars_to_cents(totals["gross_pay"])
          run.net_pay_cents = dollars_to_cents(totals["net_pay"])
          run.employer_taxes_cents = dollars_to_cents(totals["employer_taxes"])
          run.employee_taxes_cents = dollars_to_cents(totals["employee_taxes"])
          run.benefits_cents = dollars_to_cents(totals["benefits"])
          run.reimbursements_cents = dollars_to_cents(totals["reimbursements"])
          run.employee_count = (payroll["employee_compensations"] || []).size
          run.employee_compensations = payroll["employee_compensations"] || []
        end
      rescue StandardError => e
        logger.debug "Failed to persist payroll run: #{e.message}"
      end

      def dollars_to_cents(amount_string)
        return 0 if amount_string.nil? || amount_string.to_s.empty?

        (BigDecimal(amount_string.to_s) * 100).to_i
      end
    end
  end
end
