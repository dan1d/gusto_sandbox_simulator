# frozen_string_literal: true

class CreateEmployees < ActiveRecord::Migration[8.0]
  def change
    create_table :employees, id: :uuid, default: "gen_random_uuid()" do |t|
      t.references :business_type, type: :uuid, foreign_key: true, null: false
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email
      t.string :role, null: false
      t.string :department, null: false
      t.string :compensation_type, null: false, default: "hourly"
      t.integer :rate_cents, null: false
      t.boolean :active, null: false, default: true
      t.string :gusto_employee_uuid
      t.jsonb :metadata, default: {}
      t.timestamps
    end

    add_index :employees, :gusto_employee_uuid, unique: true, where: "gusto_employee_uuid IS NOT NULL"
    add_index :employees, :department
  end
end
