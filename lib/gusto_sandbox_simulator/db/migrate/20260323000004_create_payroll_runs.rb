# frozen_string_literal: true

class CreatePayrollRuns < ActiveRecord::Migration[8.0]
  def change
    create_table :payroll_runs, id: :uuid, default: "gen_random_uuid()" do |t|
      t.string :gusto_company_uuid, null: false
      t.string :gusto_payroll_id
      t.date :pay_period_start, null: false
      t.date :pay_period_end, null: false
      t.date :check_date, null: false
      t.string :status, null: false, default: "processed"
      t.integer :gross_pay_cents, null: false, default: 0
      t.integer :net_pay_cents, null: false, default: 0
      t.integer :employer_taxes_cents, null: false, default: 0
      t.integer :employee_taxes_cents, null: false, default: 0
      t.integer :benefits_cents, null: false, default: 0
      t.integer :reimbursements_cents, null: false, default: 0
      t.integer :employee_count, null: false, default: 0
      t.jsonb :employee_compensations, default: []
      t.jsonb :metadata, default: {}
      t.timestamps
    end

    add_index :payroll_runs, :gusto_payroll_id, unique: true, where: "gusto_payroll_id IS NOT NULL"
    add_index :payroll_runs, :gusto_company_uuid
    add_index :payroll_runs, %i[gusto_company_uuid pay_period_start pay_period_end],
              unique: true, name: "idx_payroll_runs_company_period"
  end
end
