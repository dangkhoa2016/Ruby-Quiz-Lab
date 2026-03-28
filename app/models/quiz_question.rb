class QuizQuestion < ApplicationRecord
  belongs_to :quiz
  belongs_to :question

  serialize :question_snapshot, coder: JSON

  validates :position, presence: true, numericality: { greater_than: 0 }
  validates :position, uniqueness: { scope: :quiz_id }

  def snapshot_text
    question_snapshot["text"]
  end

  def snapshot_title
    question_snapshot["title"]
  end

  def snapshot_description
    question_snapshot["description"]
  end

  def snapshot_explanation
    question_snapshot["explanation"]
  end

  def snapshot_answers
    question_snapshot["answers"]
  end

  def correct_answer_id
    question_snapshot["correct_answer_id"]
  end
end
