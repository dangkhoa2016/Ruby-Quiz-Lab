class Answer < ApplicationRecord
  extend Mobility
  translates :text

  belongs_to :question
  enum :status, { active: 0, inactive: 1 }

  validates :text, presence: true
end
