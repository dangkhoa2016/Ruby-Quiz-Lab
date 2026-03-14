puts "Seeding User Stats..."

UserStat.destroy_all

students = User.where(role: :student)

students.each do |student|
  completed_quizzes = student.quizzes.where(status: :submitted)
  total = completed_quizzes.count
  
  if total > 0
    avg_score = (completed_quizzes.sum(:score).to_f / total).round(1)
    
    accuracy = rand(40.0..95.0).round(1)
    last_quiz = completed_quizzes.maximum(:submitted_at)
    
    UserStat.create!(
      user: student,
      total_quizzes: total,
      average_score: avg_score,
      accuracy: accuracy,
      last_quiz_at: last_quiz
    )
  else
    UserStat.create!(
      user:   student,
      total_quizzes: 0,
      average_score: 0.0,
      accuracy: 0.0,
      last_quiz_at: nil
    )
  end
end

puts "Created #{UserStat.count} User Stats."
