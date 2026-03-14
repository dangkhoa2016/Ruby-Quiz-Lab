class CreateQuizQuestions < ActiveRecord::Migration[8.1]
  def change
    create_table :quiz_questions do |t|
      t.references :quiz,     null: false, foreign_key: true
      t.references :question, null: false, foreign_key: true
      t.integer    :position, null: false
      t.text       :question_snapshot, null: false  # JSON
      t.timestamps
    end
    add_index :quiz_questions, [:quiz_id, :position], unique: true
  end
end
