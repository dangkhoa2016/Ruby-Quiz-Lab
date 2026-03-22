class AddUniqueIndexesForViJaTopicNames < ActiveRecord::Migration[8.1]
  INDEX_NAMES = {
    "vi" => "index_topic_translations_on_lower_name_for_vi_unique",
    "ja" => "index_topic_translations_on_lower_name_for_ja_unique"
  }.freeze

  class Topic < ApplicationRecord
    self.table_name = "topics"
  end

  class TopicTranslation < ApplicationRecord
    self.table_name = "topic_translations"

    belongs_to :topic, class_name: "AddUniqueIndexesForViJaTopicNames::Topic"
  end

  def up
    INDEX_NAMES.each do |locale, index_name|
      resolve_duplicate_names_for_locale(locale)

      add_index :topic_translations,
                "LOWER(name)",
                unique: true,
                name: index_name,
                where: "locale = '#{locale}' AND name IS NOT NULL"
    end
  end

  def down
    INDEX_NAMES.each_value do |index_name|
      remove_index :topic_translations, name: index_name
    end
  end

  private

  def resolve_duplicate_names_for_locale(locale)
    duplicate_names_for_locale(locale).each do |normalized_name|
      translations = TopicTranslation
        .includes(:topic)
        .where(locale: locale)
        .where("LOWER(name) = ?", normalized_name)
        .order(:topic_id, :id)
        .to_a

      translations.drop(1).each do |translation|
        translation.update_columns(name: "#{translation.name} (#{translation.topic.slug})")
      end
    end
  end

  def duplicate_names_for_locale(locale)
    TopicTranslation
      .where(locale: locale)
      .where.not(name: nil)
      .group("LOWER(name)")
      .having("COUNT(*) > 1")
      .count
      .keys
  end
end