require 'rails_helper'

RSpec.describe UserStat, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
  end

  describe 'database defaults' do
    it 'sets default values for stats' do
      user = create(:user)
      stat = UserStat.create!(user: user)
      
      expect(stat.total_quizzes).to eq(0)
      expect(stat.average_score).to eq(0.0)
      expect(stat.accuracy).to eq(0.0)
    end
  end
end
