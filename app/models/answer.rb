class Answer < ApplicationRecord
  ANSWER_TRANSLATED_ATTRIBUTES = %i[text].freeze

  extend Mobility
  translates :text

  belongs_to :question
  enum :status, { active: 0, inactive: 1 }

  validates :text, presence: true

  def self.translated_param_keys(locales = I18n.available_locales)
    locales.flat_map do |locale|
      ANSWER_TRANSLATED_ATTRIBUTES.map { |attribute| :"#{attribute}_#{locale}" }
    end
  end

  def text_for(locale)
    if association(:translations).loaded?
      translation = translations.find { |item| item.locale.to_s == locale.to_s }
      return translation&.text
    end

    Mobility.with_locale(locale) { text }
  end
end
