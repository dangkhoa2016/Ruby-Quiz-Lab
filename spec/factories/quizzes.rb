FactoryBot.define do
  factory :quiz do
    association :user, factory: [:user, :student]
    association :topic
    
    level { :easy }
    num_questions { 10 }
    time_limit_seconds { 600 }
    locale { "vi" }
    status { :in_progress }
    score { 0 }
    started_at { Time.current }
    submitted_at { nil }

    trait :submitted do
      status { :submitted }
      submitted_at { 5.minutes.from_now }
      score { 8 }
    end

    trait :timed_out do
      status { :timed_out }
      time_limit_seconds { 60 }
      started_at { 2.hours.ago }
    end
  end
end
