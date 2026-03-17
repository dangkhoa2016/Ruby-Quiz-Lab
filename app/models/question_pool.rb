class QuestionPool < ApplicationRecord
  belongs_to :topic

  def self.refresh_for!(question)
    level_value = normalized_level(question)

    combos = [
      [question.topic_id, level_value],
      [question.topic_id, nil]
    ]
    combos.each do |topic_id, level|
      pool = find_or_initialize_by(topic_id: topic_id, level: level)
      pool.refresh!
    end
  end

  def self.normalized_level(question)
    raw_level = question.level_before_type_cast
    return raw_level if raw_level.is_a?(Integer)

    Question.levels[question.level]
  end

  def refresh!
    scope = Question.where(status: :published)
    scope = scope.where(topic_id: topic_id) if topic_id.present?
    scope = scope.where(level: level)       if level.present?
    
    self.question_ids = scope.pluck(:id)
    save!
  end
end
