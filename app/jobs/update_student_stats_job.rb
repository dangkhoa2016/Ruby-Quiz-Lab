class UpdateStudentStatsJob < ApplicationJob
  queue_as :default

  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user && user.student?

    completed_quizzes = user.quizzes.where(status: :submitted)
    total_quizzes = completed_quizzes.count

    if total_quizzes > 0
      average_score = (completed_quizzes.sum(:score).to_f / total_quizzes).round(2)

      total_answers = user.user_answers.joins(:quiz).where(quizzes: { status: :submitted }).count
      correct_answers = user.user_answers.joins(:quiz).where(quizzes: { status: :submitted }, is_correct: true).count
      accuracy = total_answers > 0 ? ((correct_answers.to_f / total_answers) * 100).round(2) : 0.0

      last_quiz_at = completed_quizzes.maximum(:submitted_at)

      stat = UserStat.find_or_initialize_by(user: user)
      stat.update!(
        total_quizzes: total_quizzes,
        average_score: average_score,
        accuracy: accuracy,
        last_quiz_at: last_quiz_at
      )
    else
      stat = UserStat.find_or_initialize_by(user: user)
      stat.update!(
        total_quizzes: 0,
        average_score: 0.0,
        accuracy: 0.0,
        last_quiz_at: nil
      )
    end
  end
end
