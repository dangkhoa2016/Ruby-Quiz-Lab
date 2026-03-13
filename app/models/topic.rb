class Topic < ApplicationRecord
  has_many :topic_translations, dependent: :destroy
  has_many :questions
  has_many :quizzes

  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9_-]+\z/, message: :invalid_slug_format }

  accepts_nested_attributes_for :topic_translations, allow_destroy: true

  def name_for(locale)
    topic_translations.find_by(locale: locale.to_s)&.name || slug
  end
end
