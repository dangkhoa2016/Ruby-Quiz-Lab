require 'rails_helper'

RSpec.describe Admin::QuestionsController, type: :controller do
  ActiveJob::Base.queue_adapter = :test
  render_views

  let(:admin) { User.create!(name: 'Admin User', email: "admin_#{SecureRandom.hex(4)}@example.com", password: 'password', role: 'admin') }
  let(:topic) { Topic.create!(slug: "ruby_#{SecureRandom.hex(4)}", name_en: "Ruby") }
  let(:question) { Question.create!(topic: topic, created_by_user: admin, level: 'easy', text: 'Sample text', text_en: 'Sample text EN') }

  before do
    sign_in admin
    allow(QuestionPool).to receive(:refresh_for!)
  end

  describe 'GET #index' do
    it 'returns successful response' do
      get :index
      expect(response).to be_successful
    end

    it 'resets Current.locale after the request completes' do
      expect(Current.locale).to be_nil

      get :index, params: { locale: :ja }

      expect(response).to be_successful
      expect(session[:locale].to_s).to eq('ja')
      expect(Current.locale).to be_nil
    end
  end

  describe 'GET #show' do
    it 'returns successful response and renders show template' do
      get :show, params: { id: question.id }

      expect(response).to have_http_status(:success)
      expect(response).to render_template(:show)
    end

    it 'preloads question and answer translations' do
      question.answers.create!(text_vi: 'Dap an', text_en: 'Answer', text_ja: '回答', is_correct: true)

      get :show, params: { id: question.id }

      loaded_question = assigns(:question)
      expect(loaded_question.association(:translations)).to be_loaded
      expect(loaded_question.association(:answers)).to be_loaded
      expect(loaded_question.answers.first.association(:translations)).to be_loaded
    end
  end

  describe 'GET #edit' do
    it 'preloads question and answer translations for form rendering' do
      question.answers.create!(text_vi: 'Dap an', text_en: 'Answer', text_ja: '回答', is_correct: true)

      get :edit, params: { id: question.id }

      loaded_question = assigns(:question)

      expect(response).to have_http_status(:success)
      expect(loaded_question.association(:translations)).to be_loaded
      expect(loaded_question.answers.first.association(:translations)).to be_loaded
    end
  end

  describe 'PATCH #update_status' do
    before do
      question.update!(
        text_vi: 'Cau hoi VI',
        text_en: 'Question EN',
        text_ja: '質問 JA'
      )

      4.times do |idx|
        question.answers.create!(
          text_vi: "Dap an #{idx + 1} VI",
          text_en: "Answer #{idx + 1} EN",
          text_ja: "回答 #{idx + 1} JA",
          is_correct: idx.zero?
        )
      end
    end

    it 'updates status and redirects' do
      expect(QuestionPool).to receive(:refresh_for!).with(question)

      patch :update_status, params: { id: question.id, status: 'published' }
      expect(question.reload.status).to eq('published')
      expect(response).to be_redirect
    end

    it 'does not update status with invalid value' do
      expect(QuestionPool).not_to receive(:refresh_for!)

      patch :update_status, params: { id: question.id, status: 'invalid_status' }
      expect(question.reload.status).to eq('draft') # Default or whatever it was
      expect(flash[:alert]).to be_present
    end
  end

  describe 'POST #create' do
    context 'with valid parameters' do
      it 'creates a new Question and returns redirect' do
        expect {
          post :create, params: { question: { topic_id: topic.id, level: 'easy', text_en: 'New', text_vi: 'New content' } }
        }.to change(Question, :count).by(1)
        expect(response).to redirect_to(admin_questions_path)
      end
    end

    context 'with invalid parameters' do
      it 'renders new template and returns unprocessable_content' do
        expect {
          post :create, params: { question: { level: 'easy' } } # Missing topic_id & text
        }.to change(Question, :count).by(0)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'PATCH #update' do
    context 'with valid params' do
      it 'updates question and redirects' do
        patch :update, params: { id: question.id, question: { level: 'medium' } }
        expect(question.reload.level).to eq('medium')
        expect(response).to redirect_to(admin_questions_path)
      end
    end

    context 'with invalid params' do
      it 'does not update and returns unprocessable_content' do
        patch :update, params: { id: question.id, question: { topic_id: nil, text_en: '', text_vi: '', text_ja: '' } }
        expect(question.reload.topic_id).not_to be_nil
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'DELETE #destroy' do
    it 'destroys the requested question' do
      question_to_delete = Question.create!(topic: topic, created_by_user: admin, level: 'easy', text: 'To delete', text_en: 'Del')
      expect {
        delete :destroy, params: { id: question_to_delete.id }
      }.to change(Question, :count).by(-1)
      expect(response).to redirect_to(admin_questions_path)
    end
  end

  describe 'POST #import' do
    let(:file) { fixture_file_upload('spec/fixtures/files/questions.csv', 'text/csv') }

    it 'enqueues ImportQuestionsJob and redirects' do
      expect {
        post :import, params: { file: file }
      }.to have_enqueued_job(ImportQuestionsJob)
      expect(response).to redirect_to(import_admin_questions_path)
    end

    it 'stores the import metadata in QuestionImport for later execution' do
      post :import, params: { file: file, locale: :en }

      question_import = QuestionImport.order(:created_at).last
      expect(question_import.temp_file_path).to be_present
      expect(question_import.requested_locale).to eq('en')
      expect(question_import.file_format).to eq('csv')
    end

    it 'keeps a new import queued when another import is already processing' do
      QuestionImport.create!(
        admin: admin,
        file_name: 'running.csv',
        file_format: 'csv',
        status: :processing,
        stage: :validating,
        active_job_id: 'running-job',
        temp_file_path: 'tmp/running.csv',
        requested_locale: 'en'
      )

      expect {
        post :import, params: { file: file, locale: :en }
      }.not_to have_enqueued_job(ImportQuestionsJob)

      latest_import = QuestionImport.order(:created_at).last
      expect(latest_import).to be_queued
      expect(latest_import.active_job_id).to be_nil
      expect(flash[:notice]).to eq(I18n.t('admin.question.messages.import_queued', locale: :en))
    end
    
    it 'redirects back with alert if file missing' do
      post :import
      expect(response).to redirect_to(import_admin_questions_path)
      expect(flash[:alert]).to be_present
    end

    it 'redirects with alert when the queue is unavailable before enqueueing' do
      allow(QueueHealth).to receive(:available?).and_return(false)

      expect {
        post :import, params: { file: file }
      }.not_to change(QuestionImport, :count)

      expect(response).to redirect_to(import_admin_questions_path)
      expect(flash[:alert]).to eq(I18n.t('admin.question.messages.import_queue_unavailable'))
    end

    it 'redirects with alert when enqueueing fails because Redis is unavailable' do
      queue_error = Errno::ECONNREFUSED.new

      allow(QueueHealth).to receive(:available?).and_return(true)
      allow(ImportQuestionsJob).to receive(:perform_later).and_raise(queue_error)
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to).and_raise(queue_error)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to).and_raise(queue_error)

      expect {
        post :import, params: { file: file }
      }.to change(QuestionImport, :count).by(1)

      expect(response).to redirect_to(import_admin_questions_path)
      expect(flash[:alert]).to eq(I18n.t('admin.question.messages.import_queue_unavailable'))
      latest_import = QuestionImport.order(:created_at).last
      expect(latest_import).to be_failed
      expect(latest_import.last_error).to eq(I18n.t('admin.question.messages.import_queue_unavailable'))
      expect(latest_import.temp_file_path).to be_present
    end

    it 'returns turbo stream directly when the queue is unavailable' do
      allow(QueueHealth).to receive(:available?).and_return(false)

      post :import, params: { file: file, locale: :en }, format: :turbo_stream

      expect(response).to have_http_status(:service_unavailable)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include('target="admin-flash"')
      expect(response.body).to include('id="admin-flash"')
      expect(response.body).to include(I18n.t('admin.question.messages.import_queue_unavailable', locale: :en))
      expect(response).not_to be_redirect
    end

    it 'returns turbo stream directly when the import starts successfully' do
      post :import, params: { file: file, locale: :en }, format: :turbo_stream

      expect(response).to have_http_status(:success)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include('target="latest-question-import-status"')
      expect(response.body).to include('target="admin-flash"')
      expect(response.body).to include('target="live-toast-region"')
      expect(response.body).to include('id="admin-flash"')
      expect(response.body).to include(I18n.t('admin.question.messages.import_started', locale: :en))
      expect(response).not_to be_redirect
    end

    it 'returns a queued message when the import is added behind another running import' do
      QuestionImport.create!(
        admin: admin,
        file_name: 'running.csv',
        file_format: 'csv',
        status: :processing,
        stage: :validating,
        active_job_id: 'running-job',
        temp_file_path: 'tmp/running.csv',
        requested_locale: 'en'
      )

      post :import, params: { file: file, locale: :en }, format: :turbo_stream

      expect(response).to have_http_status(:success)
      expect(response.body).to include(I18n.t('admin.question.messages.import_queued', locale: :en))
    end
  end

  describe 'GET #import as turbo stream' do
    it 'rejects the obsolete polling endpoint' do
      get :import, params: { locale: :en }, format: :turbo_stream

      expect(response).to have_http_status(:not_acceptable)
      expect(response.body).to be_blank
    end
  end
end
