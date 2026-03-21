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
  end
end