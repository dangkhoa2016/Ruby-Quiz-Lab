require 'rails_helper'

RSpec.describe ImportQuestionsService do
  let(:admin) { create(:user, :admin) }
  let(:topic) { create(:topic, slug: 'ruby-core') }
  let(:json_path) { Rails.root.join('spec', 'fixtures', 'files', 'questions.json') }
  let(:csv_path) { Rails.root.join('spec', 'fixtures', 'files', 'questions.csv') }
  let(:temp_json_path) { Rails.root.join('tmp', 'test_questions_service.json') }
  let(:temp_csv_path) { Rails.root.join('tmp', 'test_questions_service.csv') }
  let(:invalid_json_path) { Rails.root.join('tmp', 'test_invalid_questions_service.json') }
  let(:valid_json_question) do
    {
      'topic_slug' => topic.slug,
      'level' => 'easy',
      'title' => {
        'vi' => 'Phep cong co ban',
        'en' => 'Basic addition',
        'ja' => '基本の足し算'
      },
      'description' => {
        'vi' => 'Chon dap an dung cho phep tinh co ban.',
        'en' => 'Choose the correct answer for the basic math prompt.',
        'ja' => '基本的な計算に対する正しい答えを選んでください。'
      },
      'text' => {
        'vi' => '2+2 bằng bao nhiêu?',
        'en' => '2+2=?',
        'ja' => '2+2=?'
      },
      'explanation' => {
        'vi' => '2 cong 2 bang 4.',
        'en' => 'Two plus two equals four.',
        'ja' => '2 足す 2 は 4 です。'
      },
      'answers' => [
        {
          'text' => {
            'vi' => '3',
            'en' => '3',
            'ja' => '3'
          },
          'correct' => false
        },
        {
          'text' => {
            'vi' => '4',
            'en' => '4',
            'ja' => '4'
          },
          'correct' => true
        },
        {
          'text' => {
            'vi' => '5',
            'en' => '5',
            'ja' => '5'
          },
          'correct' => false
        },
        {
          'text' => {
            'vi' => '6',
            'en' => '6',
            'ja' => '6'
          },
          'correct' => false
        }
      ]
    }
  end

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
    def write_temp_json(payload)
      File.write(temp_json_path, JSON.dump(payload))
    end

    it 'imports questions from json and returns result' do
      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(3)
      expect(result.errors).to be_empty
      expect(Question.count).to eq(3)

      q = Question.order(:id).first
      expect(q.topic).to eq(topic)
      expect(q.level).to eq('easy')
      expect(q.title_en).to eq('Basic addition')
      expect(q.description_vi).to eq('Chon dap an dung cho phep tinh co ban.')
      expect(q.text_en).to eq('2+3=?')
      expect(q.explanation_en).to eq('Two plus three equals five, so 5 is correct.')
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
      expect(q.title_vi).to eq('Phep cong co ban')
      expect(q.description_en).to eq('Choose the correct answer for the basic math prompt.')
      expect(q.text_en).to eq('2+2=?')
      expect(q.explanation_ja).to eq('2 足す 2 は 4 です。')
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

    it 'returns a friendly error when the JSON is malformed' do
      File.write(invalid_json_path, '[{"topic_slug":"ruby-core",]')

      expect {
        ImportQuestionsService.call(invalid_json_path, 'json', admin)
      }.to raise_error(ArgumentError, I18n.t('admin.question.messages.import_json_invalid'))

      expect(Question.count).to eq(0)
      expect(File.exist?(invalid_json_path)).to be_falsey
    end

    it 'returns row errors when the json structure is valid but the data is invalid' do
      payload = [valid_json_question.deep_dup]
      payload.first['level'] = 'legendary'
      write_temp_json(payload)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(0)
      expect(result.errors).to contain_exactly(
        hash_including(
          row: 1,
          messages: include(a_string_including('is not a valid level'))
        )
      )
      expect(Question.count).to eq(0)
      expect(File.exist?(temp_json_path)).to be_falsey
    end

    it 'returns row errors when topic_slug does not exist' do
      payload = [valid_json_question.deep_dup]
      payload.first['topic_slug'] = 'missing-topic'
      write_temp_json(payload)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(0)
      expect(result.errors).to contain_exactly(
        row: 1,
        messages: [I18n.t('admin.question.messages.import_topic_not_found', slug: 'missing-topic')]
      )
      expect(Question.count).to eq(0)
      expect(File.exist?(temp_json_path)).to be_falsey
    end

    it 'returns validation errors when required fields are missing' do
      payload = [valid_json_question.deep_dup]
      payload.first.delete('title')
      write_temp_json(payload)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(0)
      expect(result.errors).to contain_exactly(
        hash_including(
          row: 1,
          messages: include(a_string_matching(/blank|khong duoc de trong|không được để trống/i))
        )
      )
      expect(Question.count).to eq(0)
      expect(File.exist?(temp_json_path)).to be_falsey
    end

    it 'fills missing locale values from the available text fallback' do
      payload = [valid_json_question.deep_dup]
      payload.first['title'] = { 'vi' => 'Chi co tieu de tieng Viet' }
      payload.first['description'] = { 'vi' => 'Chi co mo ta tieng Viet' }
      payload.first['text'] = { 'vi' => 'Chi co tieng Viet' }
      payload.first['explanation'] = { 'vi' => 'Chi co giai thich tieng Viet' }
      payload.first['answers'].each_with_index do |answer, index|
        answer['text'] = { 'vi' => "Lua chon #{index + 1}" }
      end
      write_temp_json(payload)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(1)
      question = Question.order(:id).last
      expect(question.title_vi).to eq('Chi co tieu de tieng Viet')
      expect(question.title_en).to eq('Chi co tieu de tieng Viet')
      expect(question.description_ja).to eq('Chi co mo ta tieng Viet')
      expect(question.text_vi).to eq('Chi co tieng Viet')
      expect(question.text_en).to eq('Chi co tieng Viet')
      expect(question.text_ja).to eq('Chi co tieng Viet')
      expect(question.explanation_en).to eq('Chi co giai thich tieng Viet')
      expect(question.answers.first.text_vi).to eq('Lua chon 1')
      expect(question.answers.first.text_en).to eq('Lua chon 1')
      expect(question.answers.first.text_ja).to eq('Lua chon 1')
    end

    it 'returns an error when a question already exists in the database' do
      write_temp_json([valid_json_question.deep_dup])
      first_result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(first_result.success_count).to eq(1)
      expect(Question.count).to eq(1)

      write_temp_json([valid_json_question.deep_dup])
      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(0)
      expect(result.errors).to contain_exactly(
        row: 1,
        messages: [I18n.t('admin.question.messages.import_duplicate_existing')]
      )
      expect(Question.count).to eq(1)
      expect(File.exist?(temp_json_path)).to be_falsey
    end

    it 'returns an error when the import file contains duplicate questions' do
      payload = [valid_json_question.deep_dup, valid_json_question.deep_dup]
      write_temp_json(payload)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin)

      expect(result.success_count).to eq(0)
      expect(result.errors).to contain_exactly(
        row: 2,
        messages: [I18n.t('admin.question.messages.import_duplicate_in_file')]
      )
      expect(Question.count).to eq(0)
      expect(File.exist?(temp_json_path)).to be_falsey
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
      allow(question_import).to receive(:rendered_latest_import_status).and_return('<div>ok</div>')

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

    it 'calls progress hooks for validating and saving stages' do
      payload = 3.times.map do |index|
        valid_json_question.deep_dup.tap do |row|
          row['title']['vi'] = "Tieu de #{index + 1}"
          row['title']['en'] = "Title #{index + 1}"
          row['title']['ja'] = "タイトル #{index + 1}"
          row['description']['vi'] = "Mo ta #{index + 1}"
          row['description']['en'] = "Description #{index + 1}"
          row['description']['ja'] = "説明 #{index + 1}"
          row['text']['vi'] = "Cau hoi #{index + 1}"
          row['text']['en'] = "Question #{index + 1}"
          row['text']['ja'] = "質問 #{index + 1}"
          row['explanation']['vi'] = "Giai thich #{index + 1}"
          row['explanation']['en'] = "Explanation #{index + 1}"
          row['explanation']['ja'] = "解説 #{index + 1}"
        end
      end
      write_temp_json(payload)

      progress = instance_double(QuestionImport)
      allow(progress).to receive(:mark_validating!)
      allow(progress).to receive(:update_validation_progress!)
      allow(progress).to receive(:mark_saving!)
      allow(progress).to receive(:update_saving_progress!)
      allow(progress).to receive(:update!)

      stub_const('ImportQuestionsService::SAVE_BATCH_SIZE', 2)
      stub_const('ImportQuestionsService::PROGRESS_BATCH_SIZE', 2)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin, progress: progress)

      expect(result.success_count).to eq(3)
      expect(progress).to have_received(:mark_validating!).with(total_rows: 3)
      expect(progress).to have_received(:update_validation_progress!).with(processed_rows: 2, success_count: 2, error_count: 0)
      expect(progress).to have_received(:update_validation_progress!).with(processed_rows: 3, success_count: 3, error_count: 0)
      expect(progress).to have_received(:mark_saving!).with(total_batches: 2, batch_size: 2, success_count: 3, error_count: 0)
      expect(progress).to have_received(:update_saving_progress!).with(save_processed_batches: 1, error_count: 0)
      expect(progress).to have_received(:update_saving_progress!).with(save_processed_batches: 2, error_count: 0)
      expect(progress).to have_received(:update!).with(stage: :saving, processed_rows: 3, success_count: 3, error_count: 0, last_error: nil)
    end

    it 'does not enter the saving stage when validation errors are present' do
      payload = [valid_json_question.deep_dup]
      payload.first['level'] = 'legendary'
      write_temp_json(payload)

      progress = instance_double(QuestionImport)
      allow(progress).to receive(:mark_validating!)
      allow(progress).to receive(:update_validation_progress!)
      allow(progress).to receive(:mark_saving!)
      allow(progress).to receive(:update_saving_progress!)
      allow(progress).to receive(:update!)

      result = ImportQuestionsService.call(temp_json_path, 'json', admin, progress: progress)

      expect(result.success_count).to eq(0)
      expect(progress).to have_received(:mark_validating!).with(total_rows: 1)
      expect(progress).to have_received(:update_validation_progress!).with(processed_rows: 1, success_count: 0, error_count: 1)
      expect(progress).not_to have_received(:mark_saving!)
      expect(progress).not_to have_received(:update_saving_progress!)
      expect(progress).to have_received(:update!).with(
        hash_including(stage: :validating, processed_rows: 1, success_count: 0, error_count: 1, last_error: a_string_including('valid level'))
      )
    end
  end
end
