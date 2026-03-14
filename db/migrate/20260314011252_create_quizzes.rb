class CreateQuizzes < ActiveRecord::Migration[8.1]
  def change
    create_table :quizzes do |t|
      t.references :user, null: false, foreign_key: true
      t.references :topic,   foreign_key: true               # nullable
      t.integer    :level                                     # nullable = mixed
      t.integer    :num_questions,      null: false
      t.integer    :time_limit_seconds                        # nullable = no limit
      t.string     :locale,             null: false, default: "vi"
      t.integer    :status,             null: false, default: 0  # enum
      t.integer    :score,              default: 0
      t.datetime   :started_at,         null: false
      t.datetime   :submitted_at
      t.timestamps
    end
    add_index :quizzes, :status
  end
end
