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
        status: :queued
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

      expect {
        ImportQuestionsJob.perform_now('dummy/path.csv', 'csv', admin.id, question_import.id, 'en')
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
        status: :queued
      )

      allow(ImportQuestionsService).to receive(:call).and_raise(ArgumentError, 'The JSON file is invalid.')
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)

      expect {
        described_class.perform_now('dummy/path.json', 'json', admin.id, question_import.id, 'en')
      }.to change(ActivityLog, :count).by(1)

      expect(question_import.reload).to be_failed
      expect(question_import).to be_stage_queued
      expect(question_import.last_error).to eq('The JSON file is invalid.')
    end
  end
end
