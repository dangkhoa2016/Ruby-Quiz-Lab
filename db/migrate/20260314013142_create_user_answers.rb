class CreateUserAnswers < ActiveRecord::Migration[8.1]
  def change
    create_table :user_answers do |t|
      t.references :quiz,     null: false, foreign_key: true
      t.references :question, null: false, foreign_key: true
      t.integer    :answer_id                    # nullable = skipped
      t.boolean    :is_correct, null: false, default: false
      t.datetime   :answered_at
      t.timestamps
    end
    add_index :user_answers, [:quiz_id, :question_id], unique: true
  end
end
