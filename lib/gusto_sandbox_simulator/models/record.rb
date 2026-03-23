# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    # Abstract base class for all Gusto simulator models.
    # Uses UUID primary keys via pgcrypto.
    class Record < ::ActiveRecord::Base
      self.abstract_class = true
    end
  end
end
