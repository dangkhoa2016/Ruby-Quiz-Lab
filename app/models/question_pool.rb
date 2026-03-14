class QuestionPool < ApplicationRecord
  belongs_to :topic, optional: true

  def self.refresh_for!(question)
    combos = [
      [question.topic_id, question.level],
      [question.topic_id, nil]
    ]
    combos.each do |topic_id, level|
      pool = find_or_initialize_by(topic_id: topic_id, level: level)
      pool.refresh!
    end
  end

  def refresh!
    scope = Question.where(status: :published)
    scope = scope.where(topic_id: topic_id) if topic_id.present?
    scope = scope.where(level: level)       if level.present?
    
    self.question_ids = scope.pluck(:id)
    save!
  end
end
