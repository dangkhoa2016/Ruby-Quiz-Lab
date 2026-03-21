require 'rails_helper'

RSpec.describe QuestionImport, type: :model do
  around do |example|
    Current.reset
    example.run
    Current.reset
  end

  def with_stubbed_current_time(current_time)
    allow(Time).to receive(:current).and_return(current_time)
    yield
  ensure
    RSpec::Mocks.space.proxy_for(Time).reset
  end

  describe '#mark_failed!' do
    let(:admin) { create(:user, :admin) }
    let(:question_import) do
      described_class.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued
      )
    end

    it 'does not raise when turbo broadcasts fail because Redis is unavailable' do
      queue_error = Errno::ECONNREFUSED.new

      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to).and_raise(queue_error)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to).and_raise(queue_error)
      allow(Rails.logger).to receive(:warn)

      expect {
        question_import.mark_failed!(error_message: 'Redis unavailable')
      }.not_to raise_error

      expect(Rails.logger).to have_received(:warn).with(include('[QuestionImport] Broadcast skipped')).at_least(:once)
    end
  end

  describe '#stage_description' do
    let(:admin) { create(:user, :admin, preferred_locale: 'vi') }
    let(:question_import) do
      described_class.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :failed,
        last_error: 'Example error'
      )
    end

    it 'prefers the current request locale over the admin preferred locale' do
      Current.locale = :en

      expect(question_import.stage_description).to eq(
        I18n.t('admin.question.import_progress.stage_descriptions.failed', locale: :en)
      )
    end
  end

  describe '#percent_complete' do
    it 'returns 100 for a failed import' do
      question_import = described_class.new(status: :failed, total_rows: 11, processed_rows: 11)

      expect(question_import.percent_complete).to eq(100)
    end

    it 'keeps queued imports at the upload checkpoint' do
      queued_import = described_class.new(status: :queued, stage: :queued)

      expect(queued_import.percent_complete).to eq(25)
    end

    it 'treats legacy processing state as the start of validating' do
      processing_import = described_class.new(status: :processing, stage: :processing, total_rows: 100)

      expect(processing_import.percent_complete).to eq(35)
      expect(processing_import.stage_label).to eq(
        I18n.t('admin.question.import_progress.stages.validating')
      )
    end

    it 'maps validating progress into the overall progress bar' do
      question_import = described_class.new(
        status: :processing,
        stage: :validating,
        total_rows: 100,
        processed_rows: 40
      )

      expect(question_import.validating_progress_percent).to eq(40)
      expect(question_import.percent_complete).to eq(51)
    end

    it 'maps saving batch progress into the overall progress bar' do
      question_import = described_class.new(
        status: :processing,
        stage: :saving,
        save_total_batches: 4,
        save_processed_batches: 2
      )

      expect(question_import.saving_progress_percent).to eq(50)
      expect(question_import.percent_complete).to eq(85)
    end
  end

  describe '#eta_seconds' do
    it 'estimates remaining time while validating rows' do
      with_stubbed_current_time(Time.zone.local(2026, 3, 21, 10, 0, 0)) do
        question_import = described_class.new(
          status: :processing,
          stage: :validating,
          total_rows: 10,
          processed_rows: 4,
          started_at: 30.seconds.ago
        )

        expect(question_import.eta_seconds).to eq(45)
      end
    end

    it 'estimates remaining time while saving batches' do
      with_stubbed_current_time(Time.zone.local(2026, 3, 21, 10, 0, 0)) do
        question_import = described_class.new(
          status: :processing,
          stage: :saving,
          save_total_batches: 3,
          save_processed_batches: 1,
          started_at: 20.seconds.ago
        )

        expect(question_import.eta_seconds).to eq(40)
      end
    end
  end

  describe 'progress state updates' do
    let(:question_import) do
      described_class.create!(
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued,
        stage: :queued,
        total_rows: 12,
        processed_rows: 8,
        success_count: 7,
        error_count: 1,
        last_error: 'Old error'
      )
    end

    it 'marks the import as validating and resets save progress' do
      question_import.mark_validating!(total_rows: 20)

      question_import.reload
      expect(question_import).to be_processing
      expect(question_import).to be_stage_validating
      expect(question_import.total_rows).to eq(20)
      expect(question_import.processed_rows).to eq(0)
      expect(question_import.success_count).to eq(0)
      expect(question_import.error_count).to eq(0)
      expect(question_import.last_error).to be_nil
      expect(question_import.save_batch_size).to eq(described_class::SAVE_BATCH_SIZE)
      expect(question_import.save_total_batches).to eq(0)
      expect(question_import.save_processed_batches).to eq(0)
    end

    it 'preserves the previous error when validation progress is updated without a new one' do
      question_import.update_validation_progress!(
        processed_rows: 9,
        success_count: 8,
        error_count: 1,
        last_error: ''
      )

      question_import.reload
      expect(question_import).to be_stage_validating
      expect(question_import.processed_rows).to eq(9)
      expect(question_import.success_count).to eq(8)
      expect(question_import.last_error).to eq('Old error')
    end

    it 'marks the import as saving and preserves validated counts by default' do
      question_import.update!(success_count: 16, error_count: 2, total_rows: 16)

      question_import.mark_saving!(total_batches: 4)

      question_import.reload
      expect(question_import).to be_stage_saving
      expect(question_import.processed_rows).to eq(16)
      expect(question_import.save_total_batches).to eq(4)
      expect(question_import.save_processed_batches).to eq(0)
      expect(question_import.save_batch_size).to eq(described_class::SAVE_BATCH_SIZE)
      expect(question_import.success_count).to eq(16)
      expect(question_import.error_count).to eq(2)
      expect(question_import.last_error).to be_nil
    end

    it 'marks the import as completed and finishes all save batches' do
      question_import.update!(save_total_batches: 3, save_processed_batches: 1)

      question_import.mark_completed!(success_count: 11, error_count: 1)

      question_import.reload
      expect(question_import).to be_completed
      expect(question_import).to be_stage_completed
      expect(question_import.success_count).to eq(11)
      expect(question_import.error_count).to eq(1)
      expect(question_import.save_processed_batches).to eq(3)
      expect(question_import.finished_at).to be_present
      expect(question_import.last_error).to be_nil
    end
  end

  describe '#update_saving_progress!' do
    it 'keeps the validated success count while saving batches progress' do
      question_import = described_class.create!(
        file_name: 'questions.json',
        file_format: 'json',
        status: :processing,
        stage: :saving,
        success_count: 16,
        error_count: 0,
        save_total_batches: 4,
        save_processed_batches: 0
      )

      question_import.update_saving_progress!(save_processed_batches: 1, error_count: 0)

      expect(question_import.reload.success_count).to eq(16)
      expect(question_import.save_processed_batches).to eq(1)
    end
  end

  describe 'stage helpers' do
    it 'returns the progress metric for the active stage' do
      validating_import = described_class.new(
        status: :processing,
        stage: :validating,
        processed_rows: 3,
        total_rows: 7
      )
      saving_import = described_class.new(
        status: :processing,
        stage: :saving,
        save_processed_batches: 1,
        save_total_batches: 2,
        save_batch_size: 50
      )

      expect(validating_import.stage_metric_value).to eq('3/7')
      expect(saving_import.stage_metric_value).to eq('1/2')
      expect(saving_import.save_batch_summary).to eq(
        I18n.t('admin.question.import_progress.batch_summary', size: 50, current: 1, total: 2)
      )
    end

    it 'tracks the failed stage as active in the saving step when save batches already started' do
      question_import = described_class.new(
        status: :failed,
        stage: :saving,
        total_rows: 10,
        save_total_batches: 3,
        save_processed_batches: 1
      )

      expect(question_import.stage_timeline_state('uploading')).to eq(:completed)
      expect(question_import.stage_timeline_state('validating')).to eq(:completed)
      expect(question_import.stage_timeline_state('saving')).to eq(:active)
      expect(question_import.completed_stage_count).to eq(2)
      expect(question_import.current_stage_position).to eq(3)
    end
  end

  describe '#stage_timeline_state' do
    it 'marks all timeline stages completed when the import is completed' do
      question_import = described_class.new(
        status: :completed,
        stage: :completed,
        total_rows: 16,
        processed_rows: 16,
        save_total_batches: 1,
        save_processed_batches: 1
      )

      expect(question_import.stage_timeline_state('uploading')).to eq(:completed)
      expect(question_import.stage_timeline_state('validating')).to eq(:completed)
      expect(question_import.stage_timeline_state('saving')).to eq(:completed)
    end
  end

  describe 'broadcast callbacks' do
    let(:admin) { create(:user, :admin) }

    it 'broadcasts the latest import status over turbo streams and action cable' do
      question_import = described_class.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued,
        stage: :queued
      )

      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(QuestionImportsChannel).to receive(:broadcast_to)
      allow(question_import).to receive(:rendered_latest_import_status).and_return('<div>fresh-status</div>')

      question_import.update!(status: :processing, stage: :validating, total_rows: 10)

      expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
        [admin, :question_imports],
        target: 'latest-question-import-status',
        partial: 'admin/questions/latest_import_status',
        locals: { latest_question_import: question_import, recent_question_imports: [question_import] }
      )
      expect(QuestionImportsChannel).to have_received(:broadcast_to).with(
        admin,
        hash_including(
          latest_import_status_html: '<div>fresh-status</div>',
          import_id: question_import.id,
          status: 'processing',
          stage: 'validating'
        )
      )
    end

    it 'renders the newest import for the user when an older import broadcasts progress' do
      older_import = described_class.create!(
        admin: admin,
        file_name: 'older.json',
        file_format: 'json',
        status: :queued,
        stage: :queued
      )
      newer_import = described_class.create!(
        admin: admin,
        file_name: 'newer.json',
        file_format: 'json',
        status: :queued,
        stage: :queued
      )

      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(QuestionImportsChannel).to receive(:broadcast_to)
      allow(older_import).to receive(:rendered_latest_import_status).with(newer_import, [newer_import, older_import]).and_return('<div>latest-user-status</div>')

      older_import.update!(status: :processing, stage: :validating, total_rows: 10)

      expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
        [admin, :question_imports],
        target: 'latest-question-import-status',
        partial: 'admin/questions/latest_import_status',
        locals: { latest_question_import: newer_import, recent_question_imports: [newer_import, older_import] }
      )
      expect(QuestionImportsChannel).to have_received(:broadcast_to).with(
        admin,
        hash_including(
          latest_import_status_html: '<div>latest-user-status</div>',
          import_id: newer_import.id,
          status: 'queued',
          stage: 'queued'
        )
      )
    end

    it 'calculates queue position details for queued imports' do
      QuestionImport.create!(
        admin: admin,
        file_name: 'running.json',
        file_format: 'json',
        status: :processing,
        stage: :validating,
        active_job_id: 'running-job')
      queued_import = QuestionImport.create!(
        admin: admin,
        file_name: 'queued.json',
        file_format: 'json',
        status: :queued,
        stage: :queued)

      expect(queued_import.queue_position).to eq(2)
      expect(queued_import.imports_ahead_count).to eq(1)
    end
  end

  describe '.dispatch_next_for_admin' do
    let(:admin) { create(:user, :admin) }

    it 'enqueues the oldest queued import when no import is processing' do
      older_import = described_class.create!(
        admin: admin,
        file_name: 'older.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'tmp/older.json',
        requested_locale: 'en'
      )
      described_class.create!(
        admin: admin,
        file_name: 'newer.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'tmp/newer.json',
        requested_locale: 'en'
      )

      queued_job = instance_double(ImportQuestionsJob, job_id: 'job-1', provider_job_id: 'provider-1')
      allow(ImportQuestionsJob).to receive(:perform_later).with(older_import.id).and_return(queued_job)

      dispatched_import = described_class.dispatch_next_for_admin(admin.id)

      expect(dispatched_import).to eq(older_import)
      expect(older_import.reload.active_job_id).to eq('job-1')
      expect(older_import.provider_job_id).to eq('provider-1')
    end

    it 'does not enqueue another import while one is already processing' do
      described_class.create!(
        admin: admin,
        file_name: 'running.json',
        file_format: 'json',
        status: :processing,
        stage: :validating,
        active_job_id: 'running-job',
        temp_file_path: 'tmp/running.json',
        requested_locale: 'en'
      )
      queued_import = described_class.create!(
        admin: admin,
        file_name: 'queued.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'tmp/queued.json',
        requested_locale: 'en'
      )

      allow(ImportQuestionsJob).to receive(:perform_later)

      dispatched_import = described_class.dispatch_next_for_admin(admin.id)

      expect(dispatched_import).to be_nil
      expect(ImportQuestionsJob).not_to have_received(:perform_later)
      expect(queued_import.reload.active_job_id).to be_nil
    end

    it 'enqueues the next queued import after a terminal status update' do
      finished_import = described_class.create!(
        admin: admin,
        file_name: 'finished.json',
        file_format: 'json',
        status: :processing,
        stage: :saving,
        active_job_id: 'job-finished',
        temp_file_path: 'tmp/finished.json',
        requested_locale: 'en'
      )
      queued_import = described_class.create!(
        admin: admin,
        file_name: 'queued.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'tmp/queued.json',
        requested_locale: 'en'
      )

      queued_job = instance_double(ImportQuestionsJob, job_id: 'job-next', provider_job_id: 'provider-next')
      allow(ImportQuestionsJob).to receive(:perform_later).with(queued_import.id).and_return(queued_job)
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)
      allow(QuestionImportsChannel).to receive(:broadcast_to)
      allow(finished_import).to receive(:rendered_latest_import_status).and_return('<div>done</div>')

      finished_import.mark_completed!(success_count: 1, error_count: 0)

      expect(ImportQuestionsJob).to have_received(:perform_later).with(queued_import.id)
      expect(queued_import.reload.active_job_id).to eq('job-next')
      expect(queued_import.provider_job_id).to eq('provider-next')
    end
  end
end
