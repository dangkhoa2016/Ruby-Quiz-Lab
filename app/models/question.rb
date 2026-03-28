class Question < ApplicationRecord
  QUESTION_TRANSLATED_ATTRIBUTES = %i[title description text explanation].freeze

  extend Mobility
  translates(*QUESTION_TRANSLATED_ATTRIBUTES)

  belongs_to :topic
  belongs_to :created_by_user, class_name: 'User'
  has_many :answers, dependent: :destroy

  enum :level, { easy: 0, medium: 1, hard: 2 }
  enum :status, { draft: 0, published: 1, archived: 2 }

  accepts_nested_attributes_for :answers, allow_destroy: true

  validates :title, :description, :text, :explanation, presence: true

  def self.translated_param_keys(locales = I18n.available_locales)
    locales.flat_map do |locale|
      QUESTION_TRANSLATED_ATTRIBUTES.map { |attribute| :"#{attribute}_#{locale}" }
    end
  end

  def publish_blockers
    blockers = []
    locales = I18n.available_locales
    kept_answers = answers.reject(&:marked_for_destruction?)

    blockers << :missing_question_titles if locales.any? { |locale| title_for(locale).blank? }
    blockers << :missing_question_descriptions if locales.any? { |locale| description_for(locale).blank? }
    blockers << :missing_question_translations if locales.any? { |locale| text_for(locale).blank? }
    blockers << :missing_question_explanations if locales.any? { |locale| explanation_for(locale).blank? }
    blockers << :insufficient_answers if kept_answers.size < 4
    blockers << :missing_answer_translations if kept_answers.any? { |answer| locales.any? { |locale| answer_text_for(answer, locale).blank? } }
    blockers << :missing_correct_answer unless kept_answers.any?(&:is_correct)

    blockers
  end

  def publishable?
    publish_blockers.empty?
  end

  def title_for(locale)
    translated_value_for(:title, locale)
  end

  def description_for(locale)
    translated_value_for(:description, locale)
  end

  def text_for(locale)
    translated_value_for(:text, locale)
  end

  def explanation_for(locale)
    translated_value_for(:explanation, locale)
  end

  private

  def translated_value_for(attribute, locale)
    if association(:translations).loaded?
      translation = translations.find { |item| item.locale.to_s == locale.to_s }
      return translation&.public_send(attribute)
    end

    Mobility.with_locale(locale) { public_send(attribute) }
  end

  def answer_text_for(answer, locale)
    Mobility.with_locale(locale) { answer.text }
  end
end
