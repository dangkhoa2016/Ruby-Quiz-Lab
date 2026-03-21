require 'rails_helper'

RSpec.describe ImportQuestionsJob, type: :job do
  include ActiveJob::TestHelper

  let(:admin) { create(:user, :admin, email: 'admin@example.com') }

  around do |example|
    Current.reset
    example.run
    Current.reset
  end

  describe '#perform' do
    it 'calls the service and logs activity' do
      question_import = QuestionImport.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'dummy/path.csv',
        requested_locale: 'en',
        active_job_id: 'job-123'
      )

      allow(ImportQuestionsService).to receive(:call) do |_path, _format, _admin, **kwargs|
        imported_progress = kwargs[:progress]
        expect(Current.locale).to eq(:en)
        expect(I18n.locale).to eq(:en)
        expect(imported_progress).to eq(question_import)
        double(success_count: 5, errors: [])
      end
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)
      allow_any_instance_of(described_class).to receive(:job_id).and_return('job-123')

      expect {
        ImportQuestionsJob.perform_now(question_import.id)
      }.to change(ActivityLog, :count).by(1)

      expect(ImportQuestionsService).to have_received(:call)
      expect(question_import.reload).to be_completed
      expect(question_import).to be_stage_completed
      expect(Current.locale).to be_nil
    end

    it 'marks the import as failed without re-raising user input errors' do
      question_import = QuestionImport.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'dummy/path.json',
        requested_locale: 'en',
        active_job_id: 'job-456'
      )

      allow(ImportQuestionsService).to receive(:call).and_raise(ArgumentError, 'The JSON file is invalid.')
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)
      allow_any_instance_of(described_class).to receive(:job_id).and_return('job-456')

      expect {
        described_class.perform_now(question_import.id)
      }.to change(ActivityLog, :count).by(1)

      expect(question_import.reload).to be_failed
      expect(question_import).to be_stage_queued
      expect(question_import.last_error).to eq('The JSON file is invalid.')
    end

    it 'skips stale jobs after the import has been rescheduled' do
      question_import = QuestionImport.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued,
        temp_file_path: 'dummy/path.json',
        requested_locale: 'en',
        active_job_id: 'fresh-job'
      )

      allow(ImportQuestionsService).to receive(:call)
      allow_any_instance_of(described_class).to receive(:job_id).and_return('stale-job')

      expect {
        described_class.perform_now(question_import.id)
      }.not_to change(ActivityLog, :count)

      expect(ImportQuestionsService).not_to have_received(:call)
      expect(question_import.reload).to be_queued
    end

    it 'uses the persisted file path and file format from QuestionImport' do
      question_import = QuestionImport.create!(
        admin: admin,
        file_name: 'questions.csv',
        file_format: 'csv',
        status: :queued,
        temp_file_path: 'tmp/persisted.csv',
        requested_locale: 'en',
        active_job_id: 'job-789'
      )

      allow(ImportQuestionsService).to receive(:call).and_return(double(success_count: 1, errors: []))
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)
      allow_any_instance_of(described_class).to receive(:job_id).and_return('job-789')

      described_class.perform_now(question_import.id)

      expect(ImportQuestionsService).to have_received(:call).with('tmp/persisted.csv', 'csv', admin, progress: question_import)
    end
  end
end
