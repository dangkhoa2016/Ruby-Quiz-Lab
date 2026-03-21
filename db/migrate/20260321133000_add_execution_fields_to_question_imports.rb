class AddExecutionFieldsToQuestionImports < ActiveRecord::Migration[8.1]
  def change
    add_column :question_imports, :temp_file_path, :string
    add_column :question_imports, :requested_locale, :string
  end
end
