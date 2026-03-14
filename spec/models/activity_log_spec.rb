require 'rails_helper'

RSpec.describe ActivityLog, type: :model do
  describe 'associations' do
    it { should belong_to(:user).optional }
    it { should belong_to(:admin).class_name('User').optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:event_type) }
  end

  describe 'serialization' do
    it 'serializes metadata successfully' do
      log = create(:activity_log, :for_user, metadata: { "action" => "clicked" })
      expect(log.reload.metadata).to eq({ "action" => "clicked" })
    end
  end
end
