class CreateTopics < ActiveRecord::Migration[8.1]
  def change
    create_table :topics do |t|
      t.string :slug, null: false
      t.integer :status, default: 0, null: false # 0: draft, 1: published, 2: archived

      t.timestamps
    end
    add_index :topics, :slug, unique: true
  end
end
