# frozen_string_literal: true

require "simplecov"
SimpleCov.start do
  add_filter "/spec/"
  add_filter "/db/"

  enable_coverage :branch

  minimum_coverage line: 99, branch: 95
  minimum_coverage_by_file 80
end

require "gusto_sandbox_simulator"
require "webmock/rspec"
require "factory_bot"
require "vcr"
require "database_cleaner/active_record"

# Disable all real HTTP connections
WebMock.disable_net_connect!

# Load factories
FactoryBot.definition_file_paths = [
  File.expand_path("../lib/gusto_sandbox_simulator/db/factories", __dir__),
]
FactoryBot.find_definitions

VCR.configure do |config|
  config.cassette_library_dir = "spec/cassettes"
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.filter_sensitive_data("<GUSTO_ACCESS_TOKEN>") { ENV.fetch("GUSTO_ACCESS_TOKEN", "test-token") }
  config.filter_sensitive_data("<GUSTO_COMPANY_UUID>") { ENV.fetch("GUSTO_COMPANY_UUID", "test-uuid") }
end

# Set up test database
TEST_DATABASE_URL = GustoSandboxSimulator::Database.test_database_url

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.order = :random
  config.filter_run_when_matching :focus

  config.include FactoryBot::Syntax::Methods

  # Stub Gusto credentials for all specs
  config.before do
    ENV["GUSTO_ACCESS_TOKEN"] = "test-access-token"
    ENV["GUSTO_COMPANY_UUID"] = "test-company-uuid"
    ENV["GUSTO_ENVIRONMENT"] = "demo"

    # Reset configuration for each test
    GustoSandboxSimulator.configuration = nil
  end

  # Database setup for specs tagged :db
  config.before(:suite) do
    # Suppress logging during test setup
    original_logger = GustoSandboxSimulator.logger
    GustoSandboxSimulator.configuration.logger.level = Logger::FATAL

    begin
      GustoSandboxSimulator::Database.create!(TEST_DATABASE_URL)
    rescue StandardError
      # Database may already exist
    end
    GustoSandboxSimulator::Database.connect!(TEST_DATABASE_URL)
    GustoSandboxSimulator::Database.migrate!

    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.clean_with(:truncation)
  ensure
    GustoSandboxSimulator.configuration = nil
  end

  config.around(:each, :db) do |example|
    # Ensure DB is connected (may have been disconnected by other specs)
    unless GustoSandboxSimulator::Database.connected?
      GustoSandboxSimulator::Database.connect!(TEST_DATABASE_URL)
      DatabaseCleaner.strategy = :transaction
    end

    DatabaseCleaner.cleaning do
      example.run
    end
  end
end

# Helper to stub Gusto credentials
def stub_gusto_credentials
  ENV["GUSTO_ACCESS_TOKEN"] = "test-access-token"
  ENV["GUSTO_COMPANY_UUID"] = "test-company-uuid"
end

# Base URL for Gusto demo API
def gusto_base_url
  "https://api.gusto-demo.com/v1"
end
