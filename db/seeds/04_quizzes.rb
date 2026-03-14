puts "-> Creating Quizzes..."

student = User.find_by(role: :student)
topic_ruby = Topic.find_by(slug: "ruby-core")

quiz1 = Quiz.create!(
  user: student,
  topic: topic_ruby,
  level: :easy,
  num_questions: 10,
  time_limit_seconds: 600,
  locale: "vi",
  status: :in_progress,
  started_at: Time.current
)
puts "   [+] Created Quiz 1: ID #{quiz1.id} | Status: #{quiz1.status} | For: #{student.email}"

quiz2 = Quiz.create!(
  user: student,
  topic: topic_ruby,
  level: :medium,
  num_questions: 5,
  time_limit_seconds: 300,
  locale: "en",
  status: :submitted,
  score: 4,
  started_at: 10.minutes.ago,
  submitted_at: 5.minutes.ago
)
puts "   [+] Created Quiz 2: ID #{quiz2.id} | Status: #{quiz2.status} | Score: #{quiz2.score}/#{quiz2.num_questions}"

puts "-> Finished creating Quizzes."
