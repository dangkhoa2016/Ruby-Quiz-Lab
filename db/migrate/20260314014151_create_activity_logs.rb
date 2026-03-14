class CreateActivityLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :activity_logs do |t|
      t.references :user, foreign_key: true
      t.references :admin, foreign_key: { to_table: :users }
      t.string     :event_type, null: false
      t.text       :metadata
      t.string     :ip_address
      t.datetime   :created_at, null: false
    end
    add_index :activity_logs, :event_type
    add_index :activity_logs, :created_at
  end
end
