class Quiz < ApplicationRecord
  belongs_to :user
  belongs_to :topic, optional: true

  # We'll create associations for these models soon:
  # has_many :quiz_questions, dependent: :destroy
  # has_many :user_answers, dependent: :destroy

  enum :level, { easy: 0, medium: 1, hard: 2 }, prefix: :level
  enum :status, { in_progress: 0, submitted: 1, timed_out: 2 }

  validates :num_questions, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 100 }
  validates :locale, presence: true, inclusion: { in: %w[vi en ja] }
  validates :started_at, presence: true

  def timed_out?
    return false if time_limit_seconds.nil?
    Time.current > started_at + time_limit_seconds.seconds
  end

  def duration_seconds
    return nil unless submitted_at
    (submitted_at - started_at).to_i
  end

  def percentage
    # Return 0 for now until quiz_questions table exists
    # return 0 if quiz_questions.empty?
    # ((score.to_f / quiz_questions.count) * 100).round(1)
    0
  end
end
