class CreateTopicNameTranslationsForMobilityTableBackend < ActiveRecord::Migration[8.1]
  def change
    create_table :topic_translations do |t|

      # Translated attribute(s)
      t.string :name

      t.string  :locale, null: false
      t.references :topic, null: false, foreign_key: true, index: false

      t.timestamps null: false
    end

    add_index :topic_translations, :locale, name: :index_topic_translations_on_locale
    add_index :topic_translations, [:topic_id, :locale], name: :index_topic_translations_on_topic_id_and_locale, unique: true

  end
end
