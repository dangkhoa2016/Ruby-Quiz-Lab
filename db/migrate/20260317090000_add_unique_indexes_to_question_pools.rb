class AddUniqueIndexesToQuestionPools < ActiveRecord::Migration[8.0]
  def change
    add_index :question_pools,
              [:topic_id, :level],
              unique: true,
              where: "level IS NOT NULL",
              name: "index_question_pools_on_topic_id_and_level_unique"

    add_index :question_pools,
              :topic_id,
              unique: true,
              where: "level IS NULL",
              name: "index_question_pools_on_topic_id_unique_when_level_null"
  end
end
