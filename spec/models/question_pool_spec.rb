require 'rails_helper'

RSpec.describe QuestionPool, type: :model do
  describe 'associations' do
    it { should belong_to(:topic).optional }
  end

  describe '.refresh_for!' do
    let(:topic) { create(:topic, slug: 'ruby') }
    let(:user) { create(:user) }
    let(:question) { create(:question, topic: topic, created_by_user: user, level: :easy, status: :published, text: 'Sample') }

    it 'creates or updates combos' do
      expect {
        QuestionPool.refresh_for!(question)
      }.to change(QuestionPool, :count).by(2)
    end
  end
end
