FactoryBot.define do
  factory :answer do
    association :question
    is_correct { false }
    status { :active }
    text { Faker::Lorem.sentence }

    trait :correct do
      is_correct { true }
    end

    trait :with_translations do
      after(:build) do |answer|
        Mobility.with_locale(:vi) { answer.text = "Random Vietnamese Answer" }
        Mobility.with_locale(:ja) { answer.text = "答えはランダムです" }
        Mobility.with_locale(:en) { answer.text = Faker::Lorem.sentence }
      end
    end
  end
end
