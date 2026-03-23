# frozen_string_literal: true

class CreateDailySummaries < ActiveRecord::Migration[8.0]
  def change
    create_table :daily_summaries, id: :uuid, default: 'gen_random_uuid()' do |t|
      t.string :gusto_company_uuid, null: false
      t.date :business_date, null: false
      t.integer :payroll_run_count, default: 0
      t.integer :employee_count, default: 0
      t.integer :total_gross_pay_cents, default: 0
      t.integer :total_net_pay_cents, default: 0
      t.integer :total_taxes_cents, default: 0
      t.integer :total_benefits_cents, default: 0
      t.jsonb :breakdown, default: {}
      t.timestamps
    end

    add_index :daily_summaries, %i[gusto_company_uuid business_date], unique: true
  end
end
