class CreateUserStats < ActiveRecord::Migration[8.1]
  def change
    create_table :user_stats do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.integer    :total_quizzes,  null: false, default: 0
      t.float      :average_score,  null: false, default: 0.0
      t.float      :accuracy,       null: false, default: 0.0
      t.datetime   :last_quiz_at

      t.timestamps
    end
  end
end
