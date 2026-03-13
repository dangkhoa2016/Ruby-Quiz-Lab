puts "-> Creating Questions & Answers..."

editor = User.find_by(role: :content_editor)
topic_ruby = Topic.find_by(slug: "ruby-core")
topic_rails = Topic.find_by(slug: "rails-basic")

# Question 1 - Ruby
q1 = Question.new(
  topic: topic_ruby,
  created_by_user: editor,
  level: :easy,
  status: :published
)
Mobility.with_locale(:vi) { q1.text = "Từ khóa nào được dùng để định nghĩa một class trong Ruby?" }
Mobility.with_locale(:en) { q1.text = "Which keyword is used to define a class in Ruby?" }
Mobility.with_locale(:ja) { q1.text = "Rubyでクラスを定義するために使用されるキーワードは何ですか？" }
q1.save!
puts "   [?] Question: #{q1.text(locale: :en)} (Topic: #{topic_ruby.slug})"

answers_q1 = [
  { is_correct: true,  vi: "class", en: "class", ja: "class" },
  { is_correct: false, vi: "def", en: "def", ja: "def" },
  { is_correct: false, vi: "module", en: "module", ja: "module" },
  { is_correct: false, vi: "struct", en: "struct", ja: "struct" }
]

answers_q1.each do |ans_data|
  ans = Answer.new(question: q1, is_correct: ans_data[:is_correct])
  Mobility.with_locale(:vi) { ans.text = ans_data[:vi] }
  Mobility.with_locale(:en) { ans.text = ans_data[:en] }
  Mobility.with_locale(:ja) { ans.text = ans_data[:ja] }
  ans.save!
  puts "      - Answer: #{ans.text(locale: :en)} | C: #{ans.is_correct}"
end

# Question 2 - Rails
q2 = Question.new(
  topic: topic_rails,
  created_by_user: editor,
  level: :medium,
  status: :published
)
Mobility.with_locale(:vi) { q2.text = "File nào đảm nhận việc định tuyến (routing) trong Rails?" }
Mobility.with_locale(:en) { q2.text = "Which file is responsible for routing in Rails?" }
Mobility.with_locale(:ja) { q2.text = "Railsのルーティングを担当するファイルはどれですか？" }
q2.save!
puts "   [?] Question: #{q2.text(locale: :en)} (Topic: #{topic_rails.slug})"

answers_q2 = [
  { is_correct: true,  vi: "config/routes.rb", en: "config/routes.rb", ja: "config/routes.rb" },
  { is_correct: false, vi: "app/routes.rb", en: "app/routes.rb", ja: "app/routes.rb" },
  { is_correct: false, vi: "config/application.rb", en: "config/application.rb", ja: "config/application.rb" },
  { is_correct: false, vi: "config/environments/development.rb", en: "config/environments/development.rb", ja: "config/environments/development.rb" }
]

answers_q2.each do |ans_data|
  ans = Answer.new(question: q2, is_correct: ans_data[:is_correct])
  Mobility.with_locale(:vi) { ans.text = ans_data[:vi] }
  Mobility.with_locale(:en) { ans.text = ans_data[:en] }
  Mobility.with_locale(:ja) { ans.text = ans_data[:ja] }
  ans.save!
  puts "      - Answer: #{ans.text(locale: :en)} | C: #{ans.is_correct}"
end

puts "-> Finished creating Questions & Answers."
