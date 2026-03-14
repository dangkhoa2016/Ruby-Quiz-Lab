FactoryBot.define do
  factory :quiz_question do
    association :quiz
    association :question
    
    sequence(:position) { |n| n }
    question_snapshot do
      {
        "text" => Faker::Lorem.question,
        "answers" => [
          { "id" => 1, "text" => "A" },
          { "id" => 2, "text" => "B" },
          { "id" => 3, "text" => "C" },
          { "id" => 4, "text" => "D" }
        ],
        "correct_answer_id" => 2
      }
    end
  end
end
