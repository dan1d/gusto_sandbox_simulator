# frozen_string_literal: true

module GustoSandboxSimulator
  class Configuration
    attr_accessor :company_uuid, :access_token, :environment, :api_version,
                  :log_level, :database_url, :business_type

    # Gusto API base URLs
    DEMO_URL = "https://api.gusto-demo.com/"
    PRODUCTION_URL = "https://api.gusto.com/"

    # Default API version header
    DEFAULT_API_VERSION = "2024-04-01"

    # Path to companies JSON file
    COMPANIES_FILE = File.join(File.dirname(__FILE__), "..", "..", ".env.json")

    def initialize
      @company_uuid  = ENV.fetch("GUSTO_COMPANY_UUID", nil)
      @access_token  = ENV.fetch("GUSTO_ACCESS_TOKEN", nil)
      @environment   = resolve_environment(ENV.fetch("GUSTO_ENVIRONMENT", "demo"))
      @api_version   = ENV.fetch("GUSTO_API_VERSION", DEFAULT_API_VERSION)
      @log_level     = parse_log_level(ENV.fetch("LOG_LEVEL", "INFO"))
      @business_type = ENV.fetch("BUSINESS_TYPE", "restaurant").to_sym
      @database_url  = ENV.fetch("DATABASE_URL", nil)

      # Load from .env.json if company_uuid not set in ENV
      load_from_companies_file if @company_uuid.nil? || @company_uuid.empty?
    end

    # Load configuration for a specific company from .env.json
    #
    # @param company_uuid [String, nil] Company UUID to load (nil for first company)
    # @param index [Integer, nil] Index of company in the list (0-based)
    # @return [self]
    def load_company(company_uuid: nil, index: nil)
      companies = load_companies_file
      return self if companies.empty?

      company = if company_uuid
                  companies.find { |c| c["GUSTO_COMPANY_UUID"] == company_uuid }
                elsif index
                  companies[index]
                else
                  companies.first
                end

      if company
        apply_company_config(company)
        logger.info "Loaded company: #{@company_uuid}"
      else
        logger.warn "Company not found: #{company_uuid || "index #{index}"}"
      end

      self
    end

    # List all available companies from .env.json
    #
    # @return [Array<Hash>] Array of company configs
    def available_companies
      load_companies_file.map do |c|
        {
          uuid: c["GUSTO_COMPANY_UUID"],
          name: c["GUSTO_COMPANY_NAME"],
        }
      end
    end

    def validate!
      raise ConfigurationError, "GUSTO_COMPANY_UUID is required" if company_uuid.nil? || company_uuid.empty?
      raise ConfigurationError, "GUSTO_ACCESS_TOKEN is required" if access_token.nil? || access_token.empty?

      true
    end

    def logger
      @logger ||= Logger.new($stdout).tap do |log|
        log.level = @log_level
        log.formatter = proc do |severity, datetime, _progname, msg|
          timestamp = datetime.strftime("%Y-%m-%d %H:%M:%S")
          "[#{timestamp}] #{severity.ljust(5)} | #{msg}\n"
        end
      end
    end

    # Return the configured database URL from .env.json.
    #
    # @return [String, nil] The DATABASE_URL or nil
    def self.database_url_from_file
      return nil unless File.exist?(COMPANIES_FILE)

      data = JSON.parse(File.read(COMPANIES_FILE))
      return nil if data.is_a?(Array)

      data["DATABASE_URL"]
    rescue JSON::ParserError
      nil
    end

    private

    def load_from_companies_file
      companies = load_companies_file
      return if companies.empty?

      apply_company_config(companies.first)
    end

    # Parse .env.json, supporting both the legacy array format and the
    # new object format: { "DATABASE_URL": "...", "companies": [...] }
    def load_companies_file
      return [] unless File.exist?(COMPANIES_FILE)

      data = JSON.parse(File.read(COMPANIES_FILE))
      return data if data.is_a?(Array)

      data.fetch("companies", [])
    rescue JSON::ParserError => e
      warn "Failed to parse #{COMPANIES_FILE}: #{e.message}"
      []
    end

    def apply_company_config(company)
      @company_uuid = company["GUSTO_COMPANY_UUID"]
      @access_token = company["GUSTO_ACCESS_TOKEN"] unless company["GUSTO_ACCESS_TOKEN"].to_s.empty?
    end

    def resolve_environment(env)
      case env.to_s.downcase
      when "production", "prod"
        PRODUCTION_URL
      else
        DEMO_URL
      end
    end

    def parse_log_level(level)
      case level.to_s.upcase
      when "DEBUG" then Logger::DEBUG
      when "WARN"  then Logger::WARN
      when "ERROR" then Logger::ERROR
      when "FATAL" then Logger::FATAL
      else Logger::INFO
      end
    end
  end
end
