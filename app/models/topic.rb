class Topic < ApplicationRecord
  extend Mobility

  has_many :questions
  # has_many :quizzes # TODO: Wait for Phase 2.4

  translates :name

  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9_-]+\z/, message: :invalid_slug_format }

  def name_for(locale)
    Mobility.with_locale(locale) { name } || slug
  end
end
