FactoryBot.define do
  factory :topic do
    slug { Faker::Internet.unique.slug.gsub(/[^a-z0-9_-]/, '') }
    status { 0 }

    trait :with_translations do
      after(:create) do |topic|
        %w[vi en ja].each do |locale|
          create(:topic_translation, topic: topic, locale: locale)
        end
      end
    end
  end
end
