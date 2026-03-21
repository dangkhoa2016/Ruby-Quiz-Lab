require 'rails_helper'

RSpec.describe ImportQuestionsService do
  let(:admin) { create(:user, :admin) }
  let(:topic) { create(:topic, slug: 'ruby-core') }
  let(:json_path) { Rails.root.join('spec', 'fixtures', 'files', 'questions.json') }
  let(:csv_path) { Rails.root.join('spec', 'fixtures', 'files', 'questions.csv') }
  let(:temp_json_path) { Rails.root.join('tmp', 'test_questions_service.json') }
  let(:temp_csv_path) { Rails.root.join('tmp', 'test_questions_service.csv') }
  let(:invalid_json_path) { Rails.root.join('tmp', 'test_invalid_questions_service.json') }

  before do
    topic
    # Copy the fixture to a tmp location because the service deletes it
    FileUtils.cp(json_path, temp_json_path) if File.exist?(json_path)
    FileUtils.cp(csv_path, temp_csv_path) if File.exist?(csv_path)
  end

  after do
    File.delete(temp_json_path) if File.exist?(temp_json_path)
    File.delete(temp_csv_path) if File.exist?(temp_csv_path)
    File.delete(invalid_json_path) if File.exist?(invalid_json_path)
  end

  describe '.call' do
    it 'imports questions from json and returns result' do
      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(3)
      expect(result.errors).to be_empty
      expect(Question.count).to eq(3)

      q = Question.order(:id).first
      expect(q.topic).to eq(topic)
      expect(q.level).to eq('easy')
      expect(q.text_en).to eq('2+3=?')
      expect(q.answers.count).to eq(4)

      # Verify the file is deleted
      expect(File.exist?(temp_json_path)).to be_falsey
    end

    it 'imports questions from csv and returns result' do
      result = ImportQuestionsService.call(temp_csv_path, 'csv', admin)

      expect(result.success_count).to eq(2)
      expect(result.errors).to be_empty
      expect(Question.count).to eq(2)

      q = Question.order(:id).first
      expect(q.topic).to eq(topic)
      expect(q.level).to eq('easy')
      expect(q.text_en).to eq('2+2=?')
      expect(q.answers.count).to eq(4)

      expect(File.exist?(temp_csv_path)).to be_falsey
    end

    it 'returns a friendly error when the JSON root is not an array' do
      File.write(invalid_json_path, JSON.dump({ topic_slug: 'ruby-core' }))

      expect {
        ImportQuestionsService.call(invalid_json_path, 'json', admin)
      }.to raise_error(ArgumentError, I18n.t('admin.question.messages.import_json_root_array'))

      expect(Question.count).to eq(0)
      expect(File.exist?(invalid_json_path)).to be_falsey
    end

    it 'tracks validating and saving progress in batches' do
      question_import = QuestionImport.create!(
        admin: admin,
        file_name: 'questions.json',
        file_format: 'json',
        status: :queued
      )

      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
      allow(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)

      stub_const('ImportQuestionsService::SAVE_BATCH_SIZE', 2)
      stub_const('ImportQuestionsService::PROGRESS_BATCH_SIZE', 1)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin, progress: question_import)

      expect(result.success_count).to eq(3)

      question_import.reload
      expect(question_import).to be_stage_saving
      expect(question_import.total_rows).to eq(3)
      expect(question_import.processed_rows).to eq(3)
      expect(question_import.save_batch_size).to eq(2)
      expect(question_import.save_total_batches).to eq(2)
      expect(question_import.save_processed_batches).to eq(2)
      expect(question_import.success_count).to eq(3)
      expect(question_import.error_count).to eq(0)
    end
  end
end
