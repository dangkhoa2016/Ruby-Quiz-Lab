class CreateQuestionTextTranslationsForMobilityTableBackend < ActiveRecord::Migration[8.1]
  def change
    create_table :question_translations do |t|

      # Translated attribute(s)
      t.string :text

      t.string  :locale, null: false
      t.references :question, null: false, foreign_key: true, index: false

      t.timestamps null: false
    end

    add_index :question_translations, :locale, name: :index_question_translations_on_locale
    add_index :question_translations, [:question_id, :locale], name: :index_question_translations_on_question_id_and_locale, unique: true

  end
end
