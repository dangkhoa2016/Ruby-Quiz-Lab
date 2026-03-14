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

puts "-> Creating QuizQuestions (Snapshots)..."

q1 = Question.first
QuizQuestion.create!(
  quiz: quiz1,
  question: q1,
  position: 1,
  question_snapshot: {
    "text" => q1.text(locale: quiz1.locale),
    "answers" => q1.answers.map { |a| { "id" => a.id, "text" => a.text(locale: quiz1.locale) } },
    "correct_answer_id" => q1.answers.find_by(is_correct: true).id
  }
)

q2 = Question.last
QuizQuestion.create!(
  quiz: quiz2,
  question: q2,
  position: 1,
  question_snapshot: {
    "text" => q2.text(locale: quiz2.locale),
    "answers" => q2.answers.map { |a| { "id" => a.id, "text" => a.text(locale: quiz2.locale) } },
    "correct_answer_id" => q2.answers.find_by(is_correct: true).id
  }
)

puts "   [+] Created Snapshots for Quizzes"
