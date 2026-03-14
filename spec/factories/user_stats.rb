FactoryBot.define do
  factory :user_stat do
    association :user
    total_quizzes { 5 }
    average_score { 8.5 }
    accuracy { 85.0 }
    last_quiz_at { Time.current }
  end
end
