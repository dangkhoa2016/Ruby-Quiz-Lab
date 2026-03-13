FactoryBot.define do
  factory :user do
    name { Faker::Name.name }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    password_confirmation { "password123" }
    role { :student }
    status { :active }
    preferred_locale { "vi" }

    trait :admin do
      role { :admin }
    end

    trait :content_editor do
      role { :content_editor }
    end
  end
end
