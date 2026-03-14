require 'rails_helper'

RSpec.describe ImportQuestionsService do
  let(:admin) { create(:user, :admin) }
  let(:topic) { create(:topic, slug: 'ruby') }
  let(:json_path) { Rails.root.join('spec', 'fixtures', 'files', 'questions.json') }
  let(:temp_json_path) { Rails.root.join('tmp', 'test_questions_service.json') }

  before do
    topic
    # Copy the fixture to a tmp location because the service deletes it
    FileUtils.cp(json_path, temp_json_path) if File.exist?(json_path)
  end

  after do
    File.delete(temp_json_path) if File.exist?(temp_json_path)
  end

  describe '.call' do
    it 'imports questions and returns result' do
      result = ImportQuestionsService.call(temp_json_path, 'json', admin)
      
      expect(result.success_count).to eq(2)
      expect(result.errors).to be_empty
      expect(Question.count).to eq(2)
      
      q = Question.first
      expect(q.topic).to eq(topic)
      expect(q.level).to eq('easy')
      expect(q.text_en).to eq('What is Ruby?')
      expect(q.answers.count).to eq(2)

      # Verify the file is deleted
      expect(File.exist?(temp_json_path)).to be_falsey
    end
  end
end
