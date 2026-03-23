# frozen_string_literal: true

class CreateApiRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :api_requests, id: :uuid, default: 'gen_random_uuid()' do |t|
      t.string :http_method, null: false
      t.string :url, null: false
      t.jsonb :request_payload, default: {}
      t.jsonb :response_payload, default: {}
      t.integer :response_status
      t.integer :duration_ms
      t.string :error_message
      t.string :resource_type
      t.string :resource_id
      t.string :gusto_company_uuid
      t.timestamps
    end

    add_index :api_requests, :created_at
    add_index :api_requests, :gusto_company_uuid
  end
end
