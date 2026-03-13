FactoryBot.define do
  factory :question do
    association :topic
    association :created_by_user, factory: [:user, :content_editor]
    level { :easy }
    status { :published }
    
    text { Faker::Lorem.question }

    trait :with_translations do
      after(:build) do |question|
        Mobility.with_locale(:vi) { question.text = "Vietnamese Question?" }
        Mobility.with_locale(:ja) { question.text = "日本の質問ですか？" }
        Mobility.with_locale(:en) { question.text = Faker::Lorem.question }
      end
    end
  end
end
