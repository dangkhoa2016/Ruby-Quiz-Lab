class CreateQuestionImports < ActiveRecord::Migration[8.1]
  def change
    create_table :question_imports do |t|
      t.references :admin, null: true, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      t.string :file_name, null: false
      t.string :file_format, null: false
      t.string :active_job_id
      t.string :provider_job_id
      t.integer :total_rows, null: false, default: 0
      t.integer :processed_rows, null: false, default: 0
      t.integer :success_count, null: false, default: 0
      t.integer :error_count, null: false, default: 0
      t.text :last_error
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end

    add_index :question_imports, :status
    add_index :question_imports, :created_at
    add_index :question_imports, :active_job_id
    add_index :question_imports, :provider_job_id
  end
end
