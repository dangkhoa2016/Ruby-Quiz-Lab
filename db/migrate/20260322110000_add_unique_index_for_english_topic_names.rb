class AddUniqueIndexForEnglishTopicNames < ActiveRecord::Migration[8.1]
  INDEX_NAME = "index_topic_translations_on_lower_name_for_en_unique"

  def up
    add_index :topic_translations,
              "LOWER(name)",
              unique: true,
              name: INDEX_NAME,
              where: "locale = 'en' AND name IS NOT NULL"
  end

  def down
    remove_index :topic_translations, name: INDEX_NAME
  end
end