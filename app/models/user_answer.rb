class UserAnswer < ApplicationRecord
  belongs_to :quiz
  belongs_to :question
  # belongs_to :answer, optional: true # Thêm này nếu cần liên kết trực tiếp sau này, hiện tại yêu cầu tài liệu để nullable

  validates :quiz_id, uniqueness: { scope: :question_id }

  scope :correct,   -> { where(is_correct: true) }
  scope :incorrect, -> { where(is_correct: false) }
  scope :skipped,   -> { where(answer_id: nil) }
end
