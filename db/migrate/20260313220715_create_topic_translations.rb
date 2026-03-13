class CreateTopicTranslations < ActiveRecord::Migration[8.1]
  def change
    create_table :topic_translations do |t|
      t.string :locale, null: false
      t.string :name, null: false
      t.references :topic, null: false, foreign_key: true

      t.timestamps
    end
    add_index :topic_translations, [:topic_id, :locale], unique: true
  end
end
