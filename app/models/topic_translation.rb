class TopicTranslation < ApplicationRecord
  belongs_to :topic

  LOCALES = %w[vi en ja].freeze

  validates :locale, presence: true, inclusion: { in: LOCALES }
  validates :name,   presence: true
  validates :locale, uniqueness: { scope: :topic_id }
end
