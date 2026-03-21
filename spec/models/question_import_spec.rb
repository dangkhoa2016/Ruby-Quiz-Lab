require 'rails_helper'

RSpec.describe QuestionImport, type: :model do
  around do |example|
    Current.reset
    example.run
    Current.reset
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
end