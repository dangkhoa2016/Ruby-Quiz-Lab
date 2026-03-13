FactoryBot.define do
  factory :topic do
    slug { Faker::Internet.unique.slug.gsub(/[^a-z0-9_-]/, '') }
    status { 0 }

    trait :with_translations do
      after(:build) do |topic|
        Mobility.with_locale(:vi) { topic.name = "Vietnamese Topic" }
        Mobility.with_locale(:ja) { topic.name = "日本のトピック" }
        Mobility.with_locale(:en) { topic.name = Faker::Educator.subject }
      end
    end
  end
end
