# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_03_28_060000) do
  create_table "activity_logs", force: :cascade do |t|
    t.integer "admin_id"
    t.datetime "created_at", null: false
    t.string "event_type", null: false
    t.string "ip_address"
    t.text "metadata"
    t.integer "user_id"
    t.index ["admin_id"], name: "index_activity_logs_on_admin_id"
    t.index ["created_at"], name: "index_activity_logs_on_created_at"
    t.index ["event_type"], name: "index_activity_logs_on_event_type"
    t.index ["user_id"], name: "index_activity_logs_on_user_id"
  end

  create_table "answer_translations", force: :cascade do |t|
    t.integer "answer_id", null: false
    t.datetime "created_at", null: false
    t.string "locale", null: false
    t.string "text"
    t.datetime "updated_at", null: false
    t.index ["answer_id", "locale"], name: "index_answer_translations_on_answer_id_and_locale", unique: true
    t.index ["locale"], name: "index_answer_translations_on_locale"
  end

  create_table "answers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_correct", default: false, null: false
    t.integer "question_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["question_id"], name: "index_answers_on_question_id"
  end

  create_table "question_imports", force: :cascade do |t|
    t.string "active_job_id"
    t.integer "admin_id"
    t.datetime "created_at", null: false
    t.integer "error_count", default: 0, null: false
    t.string "file_format", null: false
    t.string "file_name", null: false
    t.datetime "finished_at"
    t.text "last_error"
    t.integer "processed_rows", default: 0, null: false
    t.string "provider_job_id"
    t.string "requested_locale"
    t.integer "save_batch_size", default: 50, null: false
    t.integer "save_processed_batches", default: 0, null: false
    t.integer "save_total_batches", default: 0, null: false
    t.integer "stage", default: 0, null: false
    t.datetime "started_at"
    t.integer "status", default: 0, null: false
    t.integer "success_count", default: 0, null: false
    t.string "temp_file_path"
    t.integer "total_rows", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_question_imports_on_active_job_id"
    t.index ["admin_id"], name: "index_question_imports_on_admin_id"
    t.index ["created_at"], name: "index_question_imports_on_created_at"
    t.index ["provider_job_id"], name: "index_question_imports_on_provider_job_id"
    t.index ["status"], name: "index_question_imports_on_status"
  end

  create_table "question_pools", force: :cascade do |t|
    t.integer "level"
    t.json "question_ids"
    t.integer "topic_id", null: false
    t.index ["topic_id", "level"], name: "index_question_pools_on_topic_id_and_level_unique", unique: true, where: "level IS NOT NULL"
    t.index ["topic_id"], name: "index_question_pools_on_topic_id"
    t.index ["topic_id"], name: "index_question_pools_on_topic_id_unique_when_level_null", unique: true, where: "level IS NULL"
  end

  create_table "question_translations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.text "explanation"
    t.string "locale", null: false
    t.integer "question_id", null: false
    t.string "text"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["locale"], name: "index_question_translations_on_locale"
    t.index ["question_id", "locale"], name: "index_question_translations_on_question_id_and_locale", unique: true
  end

  create_table "questions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "created_by_user_id", null: false
    t.integer "level", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.integer "topic_id", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_user_id"], name: "index_questions_on_created_by_user_id"
    t.index ["topic_id"], name: "index_questions_on_topic_id"
  end

  create_table "quiz_questions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "position", null: false
    t.integer "question_id", null: false
    t.text "question_snapshot", null: false
    t.integer "quiz_id", null: false
    t.datetime "updated_at", null: false
    t.index ["question_id"], name: "index_quiz_questions_on_question_id"
    t.index ["quiz_id", "position"], name: "index_quiz_questions_on_quiz_id_and_position", unique: true
    t.index ["quiz_id"], name: "index_quiz_questions_on_quiz_id"
  end

  create_table "quizzes", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "level"
    t.string "locale", default: "vi", null: false
    t.integer "num_questions", null: false
    t.integer "score", default: 0
    t.datetime "started_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "submitted_at"
    t.integer "time_limit_seconds"
    t.integer "topic_id"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["status"], name: "index_quizzes_on_status"
    t.index ["topic_id"], name: "index_quizzes_on_topic_id"
    t.index ["user_id"], name: "index_quizzes_on_user_id"
  end

  create_table "topic_translations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "locale", null: false
    t.string "name"
    t.integer "topic_id", null: false
    t.datetime "updated_at", null: false
    t.index "LOWER(name)", name: "index_topic_translations_on_lower_name_for_en_unique", unique: true, where: "locale = 'en' AND name IS NOT NULL"
    t.index "LOWER(name)", name: "index_topic_translations_on_lower_name_for_ja_unique", unique: true, where: "locale = 'ja' AND name IS NOT NULL"
    t.index "LOWER(name)", name: "index_topic_translations_on_lower_name_for_vi_unique", unique: true, where: "locale = 'vi' AND name IS NOT NULL"
    t.index ["locale"], name: "index_topic_translations_on_locale"
    t.index ["topic_id", "locale"], name: "index_topic_translations_on_topic_id_and_locale", unique: true
  end

  create_table "topics", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "slug", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_topics_on_slug", unique: true
  end

  create_table "user_answers", force: :cascade do |t|
    t.integer "answer_id"
    t.datetime "answered_at"
    t.datetime "created_at", null: false
    t.boolean "is_correct", default: false, null: false
    t.integer "question_id", null: false
    t.integer "quiz_id", null: false
    t.datetime "updated_at", null: false
    t.index ["question_id"], name: "index_user_answers_on_question_id"
    t.index ["quiz_id", "question_id"], name: "index_user_answers_on_quiz_id_and_question_id", unique: true
    t.index ["quiz_id"], name: "index_user_answers_on_quiz_id"
  end

  create_table "user_stats", force: :cascade do |t|
    t.float "accuracy", default: 0.0, null: false
    t.float "average_score", default: 0.0, null: false
    t.datetime "created_at", null: false
    t.datetime "last_quiz_at"
    t.integer "total_quizzes", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_user_stats_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "name"
    t.string "preferred_locale"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "role"
    t.integer "status"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "activity_logs", "users"
  add_foreign_key "activity_logs", "users", column: "admin_id"
  add_foreign_key "answer_translations", "answers"
  add_foreign_key "answers", "questions"
  add_foreign_key "question_imports", "users", column: "admin_id"
  add_foreign_key "question_pools", "topics"
  add_foreign_key "question_translations", "questions"
  add_foreign_key "questions", "topics"
  add_foreign_key "questions", "users", column: "created_by_user_id"
  add_foreign_key "quiz_questions", "questions"
  add_foreign_key "quiz_questions", "quizzes"
  add_foreign_key "quizzes", "topics"
  add_foreign_key "quizzes", "users"
  add_foreign_key "topic_translations", "topics"
  add_foreign_key "user_answers", "questions"
  add_foreign_key "user_answers", "quizzes"
  add_foreign_key "user_stats", "users"
end
