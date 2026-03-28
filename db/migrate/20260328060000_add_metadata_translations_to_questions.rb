class AddMetadataTranslationsToQuestions < ActiveRecord::Migration[8.1]
  def change
    change_table :question_translations, bulk: true do |t|
      t.string :title
      t.text :description
      t.text :explanation
    end
  end
end
