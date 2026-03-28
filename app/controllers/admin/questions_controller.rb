class Admin::QuestionsController < Admin::BaseController
  RECENT_IMPORT_LIMIT = QuestionImport::RECENT_IMPORT_LIMIT

  before_action :set_question, only: [:show, :edit, :update, :destroy, :update_status]

  def index
    scope = Question.includes(:created_by_user, :translations, topic: :translations)
                    .order(created_at: :desc)
    @pagy, @questions = pagy(scope, items: 20)
    @active_question_import = current_user.question_imports
                                        .where(status: [:queued, :processing])
                                        .order(created_at: :desc)
                                        .first
  end

  def new
    @question = Question.new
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
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    @question.assign_attributes(question_params)
    apply_publish_rules(@question)

    if @question.save
      QuestionPool.refresh_for!(@question)
      redirect_to admin_questions_path, notice: t("admin.question.messages.updated_success")
    else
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
    load_question_import_history
    unless request.post?
      head :not_acceptable if request.format.turbo_stream?

      return
    end

    if params[:file].blank?
      respond_to_import_error(t("admin.question.messages.file_missing"), status: :unprocessable_entity)
      return
    end

    format = File.extname(params[:file].original_filename).downcase.delete(".")
    unless %w[csv json].include?(format)
      respond_to_import_error(t("admin.question.messages.format_invalid"), status: :unprocessable_entity)
      return
    end

    unless QueueHealth.available?
      respond_to_import_error(t("admin.question.messages.import_queue_unavailable"), status: :service_unavailable)
      return
    end

    file_path = save_temp_file(params[:file])
    locale = (Current.locale.presence || I18n.locale).to_s
    question_import = current_user.question_imports.create!(
      status: :queued,
      file_name: params[:file].original_filename,
      file_format: format,
      temp_file_path: file_path,
      requested_locale: locale
    )

    dispatched_import = QuestionImport.dispatch_next_for_admin(current_user.id)
    question_import.reload
    load_question_import_history

    respond_to_import_success(
      import_notice_message(question_import, dispatched_import),
      toast_type: import_notice_type(question_import, dispatched_import)
    )
  rescue StandardError => e
    File.delete(file_path) if defined?(file_path) && file_path.present? && File.exist?(file_path)
    question_import&.mark_failed!(error_message: e.message)
    load_question_import_history if current_user.present?

    if queue_unavailable_error?(e)
      question_import&.mark_failed!(error_message: queue_unavailable_message)
      Rails.logger.warn("[QuestionImport] Queue unavailable: #{e.class}: #{e.message}")
      respond_to_import_error(queue_unavailable_message, status: :service_unavailable)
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
    translated_question_keys = Question.translated_param_keys
    translated_answer_keys = Answer.translated_param_keys

    raw = params.require(:question).permit(
      :topic_id,
      :level,
      :status,
      :correct_index,
      *translated_question_keys,
      answers_attributes: [:id, *translated_answer_keys, :is_correct]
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
    QueueHealth.unavailable_error?(error)
  end

  def queue_unavailable_message
    t("admin.question.messages.import_queue_unavailable")
  end

  def render_import_turbo_stream(notice_message: nil, alert_message: nil, toast: nil, status: :ok)
    turbo_streams = [
      turbo_stream.replace(
        "latest-question-import-status",
        render_to_string(
          partial: "admin/questions/latest_import_status",
          locals: {
            latest_question_import: @latest_question_import,
            recent_question_imports: @recent_question_imports
          }
        )
      ),
      turbo_stream.replace(
        "admin-flash",
        render_to_string(
          partial: "admin/shared/flash",
          locals: {
            notice_message: notice_message,
            alert_message: alert_message,
            notice_title: nil,
            alert_title: nil
          }
        )
      )
    ]

    if toast.present?
      turbo_streams << turbo_stream.prepend(
        "live-toast-region",
        render_to_string(
          partial: "shared/toast_item",
          locals: {
            delay: toast[:delay] || 12000,
            toast: {
              type: toast[:type] || "info",
              title: toast[:title],
              message: toast[:message]
            }
          }
        )
      )
    end

    render turbo_stream: turbo_streams, status: status
  end

  def respond_to_import_success(message, toast_type: "success")
    if request.format.turbo_stream?
      render_import_turbo_stream(
        toast: {
          type: toast_type,
          message: message
        }
      )
    else
      redirect_to import_admin_questions_path, notice: message
    end
  end

  def respond_to_import_error(message, status: :unprocessable_entity)
    if request.format.turbo_stream?
      render_import_turbo_stream(alert_message: message, status: status)
    else
      redirect_to import_admin_questions_path, alert: message
    end
  end

  def load_question_import_history
    @recent_question_imports = current_user.question_imports.order(created_at: :desc, id: :desc).limit(RECENT_IMPORT_LIMIT).to_a
    @latest_question_import = @recent_question_imports.first
  end

  def import_notice_message(question_import, dispatched_import)
    if dispatched_import&.id == question_import.id
      t("admin.question.messages.import_started")
    else
      t("admin.question.messages.import_queued")
    end
  end

  def import_notice_type(question_import, dispatched_import)
    dispatched_import&.id == question_import.id ? "success" : "info"
  end
end
