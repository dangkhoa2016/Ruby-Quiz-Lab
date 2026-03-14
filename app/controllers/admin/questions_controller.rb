class Admin::QuestionsController < Admin::BaseController
  before_action :set_question, only: [:edit, :update, :destroy, :update_status]

  def index
    scope = Question.includes(:topic, :created_by_user).order(created_at: :desc)
    @pagy, @questions = pagy(scope, items: 20)
    @topics = Topic.includes(:topic_translations).order(:slug)
  end

  def new
    @question = Question.new
    @topics   = Topic.includes(:topic_translations).order(:slug)
  end

  def create
    @question = Question.new(question_params)
    @question.created_by_user = current_user
    if @question.save
      QuestionPool.refresh_for!(@question)
      redirect_to admin_questions_path, notice: t("admin.question.messages.created_success")
    else
      @topics = Topic.includes(:topic_translations).order(:slug)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @topics = Topic.includes(:topic_translations).order(:slug)
  end

  def update
    if @question.update(question_params)
      QuestionPool.refresh_for!(@question)
      redirect_to admin_questions_path, notice: t("admin.question.messages.updated_success")
    else
      @topics = Topic.includes(:topic_translations).order(:slug)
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
      @question.update!(status: new_status)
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
  end

  private

  def set_question
    @question = Question.find(params[:id])
  end

  def question_params
    raw = params.require(:question).permit(
      :topic_id,
      :level,
      :status,
      :text_vi, :text_en, :text_ja,
      answers_attributes: [:id, :text_vi, :text_en, :text_ja, :is_correct]
    )
    
    correct_index = params.dig(:question, :correct_index).to_s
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
end
