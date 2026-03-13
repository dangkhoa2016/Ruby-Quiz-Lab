FactoryBot.define do
  factory :topic_translation do
    association :topic
    locale { "vi" }
    name   { Faker::Educator.subject }
  end
end
