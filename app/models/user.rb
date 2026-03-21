class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum :role, { admin: 0, content_editor: 1, student: 2 }
  enum :status, { active: 0, inactive: 1, banned: 2 }
  has_many :quizzes
  has_many :user_answers, through: :quizzes
  has_many :activity_logs, dependent: :destroy
  has_many :question_imports, foreign_key: :admin_id, inverse_of: :admin, dependent: :nullify
  has_one  :user_stat, dependent: :destroy

  validates :name, presence: true
  validates :preferred_locale, inclusion: { in: %w[vi en ja] }, allow_nil: true

end
