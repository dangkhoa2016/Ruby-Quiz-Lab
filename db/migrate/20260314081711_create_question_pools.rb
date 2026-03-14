class CreateQuestionPools < ActiveRecord::Migration[8.1]
  def change
    create_table :question_pools do |t|
      t.references :topic, null: false, foreign_key: true
      t.integer :level
      t.json :question_ids

    end
  end
end
