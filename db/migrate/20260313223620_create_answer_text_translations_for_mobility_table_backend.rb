class CreateAnswerTextTranslationsForMobilityTableBackend < ActiveRecord::Migration[8.1]
  def change
    create_table :answer_translations do |t|

      # Translated attribute(s)
      t.string :text

      t.string  :locale, null: false
      t.references :answer, null: false, foreign_key: true, index: false

      t.timestamps null: false
    end

    add_index :answer_translations, :locale, name: :index_answer_translations_on_locale
    add_index :answer_translations, [:answer_id, :locale], name: :index_answer_translations_on_answer_id_and_locale, unique: true

  end
end
