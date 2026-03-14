class Topic < ApplicationRecord
  extend Mobility

  has_many :topic_translations, dependent: :destroy
  accepts_nested_attributes_for :topic_translations, allow_destroy: true

  has_many :questions
  has_many :quizzes

  translates :name

  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9_-]+\z/, message: :invalid_slug_format }

  def name_for(locale)
    Mobility.with_locale(locale) { name } || slug
  end
end
