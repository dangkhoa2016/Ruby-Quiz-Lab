class Admin::QuestionsController < Admin::BaseController
  before_action :set_question, only: [:show, :edit, :update, :destroy, :update_status]

  def index
    scope = Question.includes(:created_by_user, :translations, topic: :translations)
                    .order(created_at: :desc)
    @pagy, @questions = pagy(scope, items: 20)
    @topics = Topic.includes(:translations).order(:slug)
  end

  def new
    @question = Question.new
    @topics   = Topic.includes(:translations).order(:slug)
  end

  def show; end

  def create
    @question = Question.new(question_params)
    @question.created_by_user = current_user
    apply_publish_rules(@question)

    if @question.save
      QuestionPool.refresh_for!(@question)
      redirect_to admin_questions_path, notice: t("admin.question.messages.created_success")
    else
      @topics = Topic.includes(:translations).order(:slug)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @topics = Topic.includes(:translations).order(:slug)
  end

  def update
    @question.assign_attributes(question_params)
    apply_publish_rules(@question)

    if @question.save
      QuestionPool.refresh_for!(@question)
      redirect_to admin_questions_path, notice: t("admin.question.messages.updated_success")
    else
      @topics = Topic.includes(:translations).order(:slug)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @question.destroy
    redirect_to admin_questions_path, notice: t("admin.question.messages.deleted_success")
  end

  def update_status
    new_status = params[:status]
    if Question.statuses.key?(new_status)
      if new_status == "published" && @question.publish_blockers.any?
        add_publish_warning_toast(@question)
        redirect_back fallback_location: admin_questions_path,
                      alert: I18n.t("admin.question.messages.publish_blocked_status")
        return
      end

      @question.update!(status: new_status)
      QuestionPool.refresh_for!(@question)
      status_label = I18n.t("admin.question.filter.#{new_status}", default: new_status.to_s)
      redirect_back fallback_location: admin_questions_path,
                    notice: I18n.t("admin.question.messages.status_changed", status: status_label)
    else
      redirect_back fallback_location: admin_questions_path,
                    alert: I18n.t("admin.question.messages.status_invalid", default: "Trạng thái không hợp lệ.")
    end
  end

  def import
    return unless request.post?

    if params[:file].blank?
      redirect_to import_admin_questions_path, alert: t("admin.question.messages.file_missing")
      return
    end

    format = File.extname(params[:file].original_filename).downcase.delete(".")
    unless %w[csv json].include?(format)
      redirect_to import_admin_questions_path, alert: t("admin.question.messages.format_invalid")
      return
    end

    # Enqueue background job
    file_path = save_temp_file(params[:file])
    ImportQuestionsJob.perform_later(file_path, format, current_user.id)
    redirect_to admin_questions_path,
                notice: t("admin.question.messages.import_started")
  rescue StandardError => e
    if queue_unavailable_error?(e)
      Rails.logger.warn("[QuestionImport] Queue unavailable: #{e.class}: #{e.message}")
      redirect_to import_admin_questions_path,
                  alert: t("admin.question.messages.import_queue_unavailable")
    else
      raise
    end
  end

  private

  def set_question
    scope = Question.all
    if %w[show edit update].include?(action_name)
      scope = scope.includes(:translations, answers: :translations)
    end
    @question = scope.find(params[:id])
  end

  def question_params
    raw = params.require(:question).permit(
      :topic_id,
      :level,
      :status,
      :correct_index,
      :text_vi, :text_en, :text_ja,
      answers_attributes: [:id, :text_vi, :text_en, :text_ja, :is_correct]
    )

    correct_index = raw.delete(:correct_index).to_s
    if raw[:answers_attributes].present?
      raw[:answers_attributes].each do |idx, ans|
        ans[:is_correct] = (idx == correct_index)
      end
    end

    raw
  end

  def save_temp_file(uploaded_file)
    tmp = Rails.root.join("tmp", "imports", "#{SecureRandom.hex(8)}_#{uploaded_file.original_filename}")
    FileUtils.mkdir_p(tmp.dirname)
    File.binwrite(tmp, uploaded_file.read)
    tmp.to_s
  end

  def apply_publish_rules(question)
    blockers = question.publish_blockers
    return if blockers.empty?

    if question.published?
      question.status = :draft
    end

    add_publish_warning_toast(question, blockers)
  end

  def add_publish_warning_toast(question, blockers = nil)
    blockers ||= question.publish_blockers
    return if blockers.empty?

    reasons = blockers.map { |reason| I18n.t("admin.question.publish_blockers.#{reason}") }
    add_toast(
      I18n.t("admin.question.messages.publish_blocked_toast", reasons: reasons.join(" • ")),
      type: :warning,
      title: I18n.t("admin.question.messages.publish_warning_title")
    )
  end

  def queue_unavailable_error?(error)
    queue_error_classes = [
      "RedisClient::CannotConnectError",
      "RedisClient::ConnectionError",
      "RedisClient::UnsupportedServer",
      "RedisClient::CommandError",
      "Redis::CannotConnectError",
      "Errno::ECONNREFUSED"
    ]

    current = error
    while current
      return true if queue_error_classes.include?(current.class.name)
      if current.message.to_s.include?("requires Redis 6+") ||
         current.message.to_s.include?("unknown command `HELLO`")
        return true
      end
      current = current.cause
    end

    false
  end
end
