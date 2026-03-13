class CreateQuestions < ActiveRecord::Migration[8.1]
  def change
    create_table :questions do |t|
      t.references :topic, null: false, foreign_key: true
      t.integer :level, default: 0, null: false
      t.integer :status, default: 0, null: false # 0: draft, 1: published, 2: archived
      t.references :created_by_user, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
