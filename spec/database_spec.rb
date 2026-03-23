# frozen_string_literal: true

RSpec.describe GustoSandboxSimulator::Database do
  describe ".connected?" do
    before do
      # Ensure connected before each test in this group
      described_class.connect!(TEST_DATABASE_URL) unless described_class.connected?
    end

    it "returns true when database is connected" do
      expect(described_class.connected?).to be true
    end

    it "returns false when connection fails" do
      allow(ActiveRecord::Base.connection_pool).to receive(:with_connection).and_raise(StandardError)
      expect(described_class.connected?).to be false
    end
  end

  describe ".database_url" do
    context "when DATABASE_URL is in .env.json" do
      before do
        allow(GustoSandboxSimulator::Configuration).to receive(:database_url_from_file)
          .and_return("postgres://localhost/gusto_test")
      end

      it "returns the URL" do
        expect(described_class.database_url).to eq("postgres://localhost/gusto_test")
      end
    end

    context "when DATABASE_URL is not set" do
      before do
        allow(GustoSandboxSimulator::Configuration).to receive(:database_url_from_file).and_return(nil)
      end

      it "raises an error" do
        expect { described_class.database_url }.to raise_error(
          GustoSandboxSimulator::Error, /No DATABASE_URL found/
        )
      end
    end
  end

  describe ".connect!" do
    it "rejects non-PostgreSQL URLs" do
      expect { described_class.connect!("mysql://localhost/test") }
        .to raise_error(ArgumentError, /Expected a PostgreSQL URL/)
    end

    it "accepts postgres:// URLs" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      allow(ActiveRecord::Base).to receive_message_chain(:connection, :execute)
      allow(ActiveRecord::Base).to receive(:logger=)

      expect { described_class.connect!("postgres://localhost/test") }.not_to raise_error
    end

    it "accepts postgresql:// URLs" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      allow(ActiveRecord::Base).to receive_message_chain(:connection, :execute)
      allow(ActiveRecord::Base).to receive(:logger=)

      expect { described_class.connect!("postgresql://localhost/test") }.not_to raise_error
    end
  end

  describe ".test_database_url" do
    it "returns a URL with the test database name" do
      url = described_class.test_database_url(base_url: "postgres://localhost:5432/gusto_sandbox")
      expect(url).to include("gusto_simulator_test")
    end

    it "falls back to localhost when no base URL is available" do
      allow(GustoSandboxSimulator::Configuration).to receive(:database_url_from_file).and_return(nil)
      url = described_class.test_database_url
      expect(url).to eq("postgres://localhost:5432/gusto_simulator_test")
    end

    it "handles invalid URIs gracefully" do
      url = described_class.test_database_url(base_url: "not a url ://")
      expect(url).to eq("postgres://localhost:5432/gusto_simulator_test")
    end
  end

  describe ".create!" do
    it "handles already-existing databases gracefully" do
      # The test database already exists from suite setup
      expect { described_class.create!(TEST_DATABASE_URL) }.not_to raise_error
    end
  end

  describe ".drop!" do
    it "handles non-existent databases gracefully" do
      non_existent_url = TEST_DATABASE_URL.sub("gusto_simulator_test", "gusto_nonexistent_db_xyz")
      expect { described_class.drop!(non_existent_url) }.not_to raise_error
    end

    it "drops and recreates a database" do
      temp_url = TEST_DATABASE_URL.sub("gusto_simulator_test", "gusto_sim_drop_test")
      described_class.create!(temp_url)
      expect { described_class.drop!(temp_url) }.not_to raise_error
    end
  end

  describe ".create! with a fresh database" do
    it "creates and then drops a new database" do
      fresh_url = TEST_DATABASE_URL.sub("gusto_simulator_test", "gusto_sim_fresh_test")
      # Clean up first in case leftover
      begin
        described_class.drop!(fresh_url)
      rescue StandardError
        nil
      end

      expect { described_class.create!(fresh_url) }.not_to raise_error

      # Clean up
      described_class.drop!(fresh_url)
    end
  end

  describe ".migrate!" do
    before do
      described_class.connect!(TEST_DATABASE_URL) unless described_class.connected?
    end

    it "does not raise when migrations are already applied" do
      expect { described_class.migrate! }.not_to raise_error
    end
  end

  describe ".disconnect!" do
    after do
      # Always reconnect for remaining tests
      described_class.connect!(TEST_DATABASE_URL) unless described_class.connected?
    end

    it "disconnects and can reconnect" do
      described_class.disconnect!
      expect(described_class.connected?).to be false

      described_class.connect!(TEST_DATABASE_URL)
      expect(described_class.connected?).to be true
    end
  end

  describe ".drop! with a real error" do
    it "re-raises non-does-not-exist errors" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      conn = double("connection")
      allow(ActiveRecord::Base).to receive(:connection).and_return(conn)
      allow(conn).to receive(:drop_database)
        .and_raise(ActiveRecord::StatementInvalid.new("permission denied"))
      allow(ActiveRecord::Base.connection_pool).to receive(:disconnect!)

      expect { described_class.drop!("postgres://localhost/test_db") }
        .to raise_error(ActiveRecord::StatementInvalid, /permission denied/)
    end
  end

  describe ".create! re-raises unexpected errors" do
    it "re-raises non-already-exists errors" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      conn = double("connection")
      allow(ActiveRecord::Base).to receive(:connection).and_return(conn)
      allow(conn).to receive(:create_database)
        .and_raise(ActiveRecord::StatementInvalid.new("permission denied"))
      allow(ActiveRecord::Base.connection_pool).to receive(:disconnect!)

      expect { described_class.create!("postgres://localhost/test_db") }
        .to raise_error(ActiveRecord::StatementInvalid, /permission denied/)
    end
  end

  describe ".ensure_connected! when not connected" do
    it "raises Error" do
      allow(described_class).to receive(:connected?).and_return(false)
      expect { described_class.migrate! }
        .to raise_error(GustoSandboxSimulator::Error, /Database not connected/)
    end
  end

  describe ".connect! with credentials in URL" do
    it "sanitizes URL in log output" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      allow(ActiveRecord::Base).to receive_message_chain(:connection, :execute)
      allow(ActiveRecord::Base).to receive(:logger=)

      expect { described_class.connect!("postgres://user:secret@localhost/test") }.not_to raise_error
    end
  end

  describe ".drop! when database does not exist (StatementInvalid)" do
    it "logs that database does not exist" do
      allow(ActiveRecord::Base).to receive(:establish_connection)
      conn = double("connection")
      allow(ActiveRecord::Base).to receive(:connection).and_return(conn)
      allow(conn).to receive(:drop_database)
        .and_raise(ActiveRecord::StatementInvalid.new("database \"foo\" does not exist"))
      allow(ActiveRecord::Base.connection_pool).to receive(:disconnect!)

      expect { described_class.drop!("postgres://localhost/foo") }.not_to raise_error
    end
  end

  describe ".load_factories! when factories directory does not exist" do
    it "handles missing factories gracefully" do
      described_class.instance_variable_set(:@factories_loaded, false)
      allow(Dir).to receive(:exist?).and_return(false)

      expect { described_class.send(:load_factories!) }.not_to raise_error
    end
  end

  describe "sanitize_url with invalid URI" do
    it "falls back to regex sanitization" do
      result = described_class.send(:sanitize_url, "postgres://user:pass@host/db with spaces")
      expect(result).not_to include("pass")
    end
  end

  describe ".seed!", :db do
    before do
      described_class.connect!(TEST_DATABASE_URL) unless described_class.connected?
    end

    it "delegates to Seeder" do
      result = described_class.seed!(business_type: :restaurant)
      expect(result[:business_types]).to eq(1)
      expect(result[:employees]).to eq(14)
    end
  end
end
