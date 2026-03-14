class Admin::DashboardController < Admin::BaseController
  def index
    @total_questions = Question.count
    @total_topics = Topic.count
    @total_students = User.student.count
  end
end
