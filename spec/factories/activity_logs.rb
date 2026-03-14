FactoryBot.define do
  factory :activity_log do
    event_type { "user_login" }
    metadata { { "browser" => "Chrome", "os" => "Windows" } }
    ip_address { "127.0.0.1" }
    
    trait :for_user do
      association :user
    end

    trait :for_admin do
      association :admin, factory: :user, role: :admin
    end
  end
end
