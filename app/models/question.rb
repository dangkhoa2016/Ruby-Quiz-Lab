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

  def text_for(locale)
    Mobility.with_locale(locale) { text }
  end
end
