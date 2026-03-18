class Admin::TopicsController < Admin::BaseController
  before_action :set_topic, only: [:show, :edit, :update, :destroy]

  def index
    @topics = Topic.includes(:translations, :questions).order(:slug)
    @pagy, @topics = pagy(@topics)
  end

  def new
    @topic = Topic.new
  end

  def show; end

  def create
    @topic = Topic.new(topic_params)
    if @topic.save
      redirect_to admin_topics_path, notice: t("admin.topics.created_success")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @topic.update(topic_params)
      redirect_to admin_topics_path, notice: t("admin.topics.updated_success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @topic.questions.exists?
      redirect_to admin_topics_path, alert: t("admin.topics.cannot_delete_with_questions")
    else
      @topic.destroy
      redirect_to admin_topics_path, notice: t("admin.topics.deleted_success")
    end
  end

  private

  def set_topic
    scope = Topic.all
    scope = scope.includes(:translations) if action_name == "show"
    @topic = scope.find(params[:id])
  end

  def topic_params
    params.require(:topic).permit(:slug, :name_vi, :name_en, :name_ja, :status)
  end
end
