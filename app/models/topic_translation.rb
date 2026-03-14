class TopicTranslation < ApplicationRecord
  belongs_to :topic
  validates :locale, presence: true
end
