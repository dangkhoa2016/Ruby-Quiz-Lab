FactoryBot.define do
  factory :user_answer do
    association :quiz
    association :question
    
    answer_id { 1 }
    is_correct { false }
    answered_at { Time.current }

    trait :correct do
      is_correct { true }
    end

    trait :skipped do
      answer_id { nil }
      is_correct { false }
    end
  end
end
