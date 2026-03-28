FactoryBot.define do
  factory :question do
    association :topic
    association :created_by_user, factory: [:user, :content_editor]
    level { :easy }
    status { :published }
    
    title { Faker::Lorem.sentence(word_count: 4) }
    description { Faker::Lorem.sentence(word_count: 10) }
    text { Faker::Lorem.question }
    explanation { Faker::Lorem.sentence(word_count: 12) }

    trait :with_translations do
      after(:build) do |question|
        Mobility.with_locale(:vi) { question.title = "Cau hoi tieng Viet" }
        Mobility.with_locale(:vi) { question.description = "Mo ta cau hoi bang tieng Viet." }
        Mobility.with_locale(:vi) { question.text = "Vietnamese Question?" }
        Mobility.with_locale(:vi) { question.explanation = "Giai thich dap an dung bang tieng Viet." }
        Mobility.with_locale(:ja) { question.title = "日本語の問題タイトル" }
        Mobility.with_locale(:ja) { question.description = "日本語の問題説明です。" }
        Mobility.with_locale(:ja) { question.text = "日本の質問ですか？" }
        Mobility.with_locale(:ja) { question.explanation = "日本語で正解を説明します。" }
        Mobility.with_locale(:en) { question.title = "English Question Title" }
        Mobility.with_locale(:en) { question.description = "English question description." }
        Mobility.with_locale(:en) { question.text = Faker::Lorem.question }
        Mobility.with_locale(:en) { question.explanation = "English explanation for the correct answer." }
      end
    end
  end
end
