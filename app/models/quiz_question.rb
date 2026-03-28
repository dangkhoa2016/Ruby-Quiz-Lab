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

  def snapshot_title_for(locale)
    snapshot_value_for(locale, "title")
  end

  def snapshot_description_for(locale)
    snapshot_value_for(locale, "description")
  end

  def snapshot_text_for(locale)
    snapshot_value_for(locale, "text")
  end

  def snapshot_explanation_for(locale)
    snapshot_value_for(locale, "explanation")
  end

  def snapshot_answers_for(locale)
    localized_value = localized_snapshot_for(locale)["answers"]
    localized_value.presence || translated_answers_fallback(locale) || snapshot_answers || []
  end

  def correct_answer_id
    question_snapshot["correct_answer_id"]
  end

  def available_snapshot_locales
    localized_content.keys.presence || Array(quiz&.locale.presence || I18n.locale).map(&:to_s)
  end

  private

  def localized_snapshot_for(locale)
    localized_content[locale.to_s] || {}
  end

  def localized_content
    question_snapshot.fetch("localized_content", {})
  end

  def snapshot_value_for(locale, attribute)
    localized_value = localized_snapshot_for(locale)[attribute]
    return localized_value if localized_value.present?

    fallback_value = translated_question_value(attribute, locale)
    return fallback_value if fallback_value.present?

    question_snapshot[attribute]
  end

  def translated_question_value(attribute, locale)
    return unless question

    case attribute
    when "title"
      question.title_for(locale)
    when "description"
      question.description_for(locale)
    when "text"
      question.text_for(locale)
    when "explanation"
      question.explanation_for(locale)
    end
  end

  def translated_answers_fallback(locale)
    return unless question

    active_answers = question.answers.active.to_a
    answers_by_id = active_answers.index_by(&:id)
    snapshot_answer_ids = Array(snapshot_answers).filter_map { |answer| answer["id"]&.to_i }

    ordered_answers = if snapshot_answer_ids.present?
      snapshot_answer_ids.filter_map { |answer_id| answers_by_id[answer_id] }
    else
      active_answers
    end

    return if ordered_answers.empty?

    ordered_answers.map do |answer|
      {
        "id" => answer.id,
        "text" => answer.text_for(locale)
      }
    end
  end
end
