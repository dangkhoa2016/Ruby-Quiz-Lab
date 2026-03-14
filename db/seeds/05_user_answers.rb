puts "-> Creating User Answers..."

quiz1 = Quiz.find_by(status: :in_progress)
q1 = quiz1.quiz_questions.first.question

# User trả lời quiz 1 (in_progress), chọn đáp án sai (ví dụ "def")
wrong_ans_q1 = q1.answers.find_by(is_correct: false)
UserAnswer.create!(
  quiz: quiz1,
  question: q1,
  answer_id: wrong_ans_q1.id,
  is_correct: false,
  answered_at: Time.current
)
puts "   [+] Created UserAnswer for Quiz #{quiz1.id}: Incorrect"

quiz2 = Quiz.find_by(status: :submitted)
q2 = quiz2.quiz_questions.first.question

# User trả lời quiz 2 (submitted), chọn đáp án đúng
correct_ans_q2 = q2.answers.find_by(is_correct: true)
UserAnswer.create!(
  quiz: quiz2,
  question: q2,
  answer_id: correct_ans_q2.id,
  is_correct: true,
  answered_at: 6.minutes.ago
)
puts "   [+] Created UserAnswer for Quiz #{quiz2.id}: Correct"

puts "-> Finished creating User Answers."
