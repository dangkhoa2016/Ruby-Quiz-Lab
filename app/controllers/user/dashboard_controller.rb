class User::DashboardController < User::BaseController
  def index
    stat = current_user.user_stat
    @recent_quizzes = current_user.quizzes
                                  .includes(:topic)
                                  .order(created_at: :desc)
                                  .limit(5)
    @total_quizzes = stat&.total_quizzes || 0
    @average_score = stat&.average_score || 0.0
    @accuracy = stat&.accuracy || 0.0
  end
end
