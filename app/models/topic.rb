class Topic < ApplicationRecord
  NAME_UNIQUENESS_LOCALES = %w[en vi ja].freeze

  extend Mobility

  before_validation :assign_slug_from_english_name

  has_many :topic_translations, dependent: :destroy
  accepts_nested_attributes_for :topic_translations, allow_destroy: true

  has_many :questions
  has_many :quizzes

  translates :name

  validates :name_en, presence: true
  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9_-]+\z/, message: :invalid_slug_format }
  validate :localized_names_must_be_unique

  def name_for(locale)
    if association(:translations).loaded?
      translation = translations.find { |item| item.locale.to_s == locale.to_s }
      return translation&.name.presence || slug
    end

    Mobility.with_locale(locale) { name } || slug
  end

  private

  def assign_slug_from_english_name
    return if slug.present?

    base_slug = name_en.to_s.parameterize
    return if base_slug.blank?

    self.slug = next_available_slug(base_slug)
  end

  def next_available_slug(base_slug)
    candidate = base_slug
    suffix = 2

    while Topic.where.not(id: id).exists?(slug: candidate)
      candidate = "#{base_slug}-#{suffix}"
      suffix += 1
    end

    candidate
  end

  def localized_names_must_be_unique
    NAME_UNIQUENESS_LOCALES.each do |locale|
      validate_unique_name_for_locale(locale)
    end
  end

  def validate_unique_name_for_locale(locale)
    attribute_name = "name_#{locale}"
    normalized_name = public_send(attribute_name).to_s.strip
    return if normalized_name.blank?

    duplicate_exists = Topic
      .joins(:topic_translations)
      .where(topic_translations: { locale: locale })
      .where("LOWER(topic_translations.name) = ?", normalized_name.downcase)
      .where.not(id: id)
      .exists?

    errors.add(attribute_name, :taken) if duplicate_exists
  end
end
