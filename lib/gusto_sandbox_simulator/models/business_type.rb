# frozen_string_literal: true

module GustoSandboxSimulator
  module Models
    class BusinessType < Record
      has_many :employees, dependent: :destroy

      validates :key, presence: true, uniqueness: true
      validates :name, presence: true
      validates :industry, presence: true
    end
  end
end
