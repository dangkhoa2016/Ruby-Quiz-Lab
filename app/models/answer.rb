class Answer < ApplicationRecord
  extend Mobility
  translates :text

  belongs_to :question
  enum :status, { active: 0, inactive: 1 }

  validates :text, presence: true

  def text_for(locale)
    if association(:translations).loaded?
      translation = translations.find { |item| item.locale.to_s == locale.to_s }
      return translation&.text
    end

    Mobility.with_locale(locale) { text }
  end
end
