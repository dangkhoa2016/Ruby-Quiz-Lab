class Question < ApplicationRecord
  extend Mobility
  translates :text

  belongs_to :topic
  belongs_to :created_by_user, class_name: 'User'
  has_many :answers, dependent: :destroy

  enum :level, { easy: 0, medium: 1, hard: 2 }
  enum :status, { draft: 0, published: 1, archived: 2 }

  accepts_nested_attributes_for :answers, allow_destroy: true

  # RSpec validations require
  validates :text, presence: true

  def publish_blockers
    blockers = []
    locales = I18n.available_locales
    kept_answers = answers.reject(&:marked_for_destruction?)

    blockers << :missing_question_translations if locales.any? { |locale| text_for(locale).blank? }
    blockers << :insufficient_answers if kept_answers.size < 4
    blockers << :missing_answer_translations if kept_answers.any? { |answer| locales.any? { |locale| answer_text_for(answer, locale).blank? } }
    blockers << :missing_correct_answer unless kept_answers.any?(&:is_correct)

    blockers
  end

  def publishable?
    publish_blockers.empty?
  end

  def text_for(locale)
    if association(:translations).loaded?
      translation = translations.find { |item| item.locale.to_s == locale.to_s }
      return translation&.text
    end

    Mobility.with_locale(locale) { text }
  end

  private

  def answer_text_for(answer, locale)
    Mobility.with_locale(locale) { answer.text }
  end
end
