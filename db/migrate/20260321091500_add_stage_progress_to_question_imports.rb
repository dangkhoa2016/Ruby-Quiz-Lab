class AddStageProgressToQuestionImports < ActiveRecord::Migration[8.1]
  def up
    add_column :question_imports, :stage, :integer, null: false, default: 0
    add_column :question_imports, :save_batch_size, :integer, null: false, default: 50
    add_column :question_imports, :save_total_batches, :integer, null: false, default: 0
    add_column :question_imports, :save_processed_batches, :integer, null: false, default: 0

    execute <<~SQL.squish
      UPDATE question_imports
      SET stage = CASE status
        WHEN 0 THEN 0
        WHEN 1 THEN 1
        WHEN 2 THEN 4
        WHEN 3 THEN 5
        ELSE 0
      END
    SQL
  end

  def down
    remove_column :question_imports, :save_processed_batches
    remove_column :question_imports, :save_total_batches
    remove_column :question_imports, :save_batch_size
    remove_column :question_imports, :stage
  end
end