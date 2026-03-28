class User::QuizzesController < ApplicationController
  before_action :authenticate_quiz_actor!
  before_action :set_quiz, only: %i[show submit result]
  before_action :authorize_quiz_access!, only: %i[show submit result]
  before_action :mark_quiz_as_timed_out!, only: %i[show submit]

  layout "quiz"

  helper_method :current_quiz_user, :quiz_actor_admin?, :quiz_return_path, :quiz_return_label, :quiz_logout_path

  QUIZ_QUESTION_COUNT_OPTIONS = [5, 10, 15, 20].freeze
  DEFAULT_QUESTION_COUNT = 10
  DEFAULT_TIME_LIMIT_SECONDS = 15.minutes.to_i

  def new
    load_quiz_dependencies
    @quiz_form = default_quiz_form
  end

  def create
    load_quiz_dependencies
    @quiz_form = default_quiz_form.merge(quiz_form_params.to_h.symbolize_keys)

    requested_count = @quiz_form[:num_questions].to_i
    available_questions = filtered_questions(@quiz_form)

    if available_questions.size < requested_count
      flash.now[:alert] = t("user.quizzes.not_enough_questions", count: available_questions.size, requested: requested_count)
      render :new, status: :unprocessable_entity
      return
    end

    quiz = nil
    Quiz.transaction do
      quiz = current_quiz_user.quizzes.create!(
        topic_id: @quiz_form[:topic_id].presence,
        level: @quiz_form[:level].presence,
        num_questions: requested_count,
        locale: quiz_locale,
        started_at: Time.current,
        time_limit_seconds: DEFAULT_TIME_LIMIT_SECONDS,
        status: :in_progress
      )

      available_questions.sample(requested_count).each_with_index do |question, index|
        quiz.quiz_questions.create!(
          question: question,
          position: index + 1,
          question_snapshot: question_snapshot(question, quiz.locale)
        )
      end
    end

    redirect_to user_quiz_path(quiz), notice: t("user.quizzes.created_notice")
  end

  def show
    @quiz_questions = @quiz.quiz_questions.order(:position)
    @remaining_seconds = remaining_seconds_for(@quiz)
  end

  def submit
    if @quiz.submitted? || @quiz.timed_out?
      redirect_to result_user_quiz_path(@quiz), alert: t("user.quizzes.time_expired")
      return
    end

    submitted_answers = params.fetch(:answers, {})
    score = 0

    Quiz.transaction do
      @quiz.user_answers.delete_all

      @quiz.quiz_questions.order(:position).each do |quiz_question|
        answer_id = submitted_answers[quiz_question.id.to_s].presence&.to_i
        correct = answer_id.present? && answer_id == quiz_question.correct_answer_id.to_i
        score += 1 if correct

        @quiz.user_answers.create!(
          question_id: quiz_question.question_id,
          answer_id: answer_id,
          is_correct: correct,
          answered_at: Time.current
        )
      end

      @quiz.update!(status: :submitted, submitted_at: Time.current, score: score)
    end

    enqueue_stats_refresh!(@quiz.user_id)

    redirect_to result_user_quiz_path(@quiz), notice: t("user.quizzes.submitted_notice")
  end

  def result
    @quiz_questions = @quiz.quiz_questions.order(:position)
    @user_answers = @quiz.user_answers.index_by(&:question_id)
  end

  private

  def authenticate_quiz_actor!
    return if current_quiz_user.present?

    redirect_to new_student_session_path, alert: t("user.auth.must_sign_in")
  end

  def current_quiz_user
    current_student || current_quiz_admin
  end

  def current_quiz_admin
    admin = current_user
    admin if admin&.admin?
  end

  def quiz_actor_admin?
    current_quiz_admin.present? && current_student.blank?
  end

  def quiz_return_path
    return admin_root_path if quiz_actor_admin?
    return user_root_path if current_student.present?

    root_path
  end

  def quiz_return_label
    quiz_actor_admin? ? t("home.index.secondary_admin") : t("home.index.secondary_student")
  end

  def quiz_logout_path
    quiz_actor_admin? ? destroy_user_session_path : destroy_student_session_path
  end

  def set_quiz
    @quiz = Quiz.includes(
      :topic,
      :user_answers,
      quiz_questions: { question: [:translations, { answers: :translations }] }
    ).find(params[:id])
  end

  def authorize_quiz_access!
    return if @quiz.user_id == current_quiz_user.id

    redirect_to quiz_return_path, alert: t("user.quizzes.owner_forbidden")
  end

  def mark_quiz_as_timed_out!
    return unless @quiz.in_progress? && @quiz.timed_out?

    @quiz.update!(status: :timed_out, submitted_at: Time.current)
    redirect_to result_user_quiz_path(@quiz), alert: t("user.quizzes.time_expired")
  end

  def load_quiz_dependencies
    @topics = Topic.includes(:translations).order(:slug)
    @topic_question_counts = available_question_counts_by_topic
    @question_count_options = QUIZ_QUESTION_COUNT_OPTIONS
    @level_options = Quiz.levels.keys
  end

  def default_quiz_form
    {
      topic_id: params[:topic_id].presence,
      level: params[:level].presence,
      num_questions: DEFAULT_QUESTION_COUNT
    }
  end

  def quiz_form_params
    params.require(:quiz).permit(:topic_id, :level, :num_questions)
  end

  def filtered_questions(form)
    scope = Question.includes(:translations, answers: :translations).where(status: :published)
    scope = scope.where(topic_id: form[:topic_id]) if form[:topic_id].present?
    scope = scope.where(level: form[:level]) if form[:level].present?

    scope.to_a.select { |question| question.answers.active.size >= 4 }
  end

  def available_question_counts_by_topic
    eligible_question_ids = Question.joins(:answers)
                                   .where(status: :published, answers: { status: Answer.statuses[:active] })
                                   .group("questions.id")
                                   .having("COUNT(answers.id) >= 4")
                                   .select(:id)

    Question.where(id: eligible_question_ids).group(:topic_id).count
  end

  def question_snapshot(question, locale)
    snapshot_locales = I18n.available_locales.map(&:to_s)
    active_answers = question.answers.active.to_a
    localized_content = snapshot_locales.index_with do |snapshot_locale|
      {
        "title" => question.title_for(snapshot_locale),
        "description" => question.description_for(snapshot_locale),
        "text" => question.text_for(snapshot_locale),
        "explanation" => question.explanation_for(snapshot_locale),
        "answers" => active_answers.map do |answer|
          {
            "id" => answer.id,
            "text" => answer.text_for(snapshot_locale)
          }
        end
      }
    end

    {
      "title" => localized_content.dig(locale.to_s, "title"),
      "description" => localized_content.dig(locale.to_s, "description"),
      "text" => localized_content.dig(locale.to_s, "text"),
      "explanation" => localized_content.dig(locale.to_s, "explanation"),
      "answers" => localized_content.dig(locale.to_s, "answers"),
      "localized_content" => localized_content,
      "correct_answer_id" => active_answers.find(&:is_correct).id
    }
  end

  def quiz_locale
    current_quiz_user.preferred_locale.presence || I18n.locale.to_s
  end

  def remaining_seconds_for(quiz)
    return nil if quiz.time_limit_seconds.blank?

    [quiz.time_limit_seconds - (Time.current - quiz.started_at).to_i, 0].max
  end

  def enqueue_stats_refresh!(user_id)
    UpdateStudentStatsJob.perform_later(user_id)
  rescue RedisClient::CannotConnectError, RedisClient::ConnectionError, Errno::ECONNREFUSED
    UpdateStudentStatsJob.perform_now(user_id)
  end
end