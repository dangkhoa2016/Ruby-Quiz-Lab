require 'rails_helper'

RSpec.describe TopicTranslation, type: :model do
  describe 'associations' do
    it { should belong_to(:topic) }
  end

  describe 'validations' do
    it { should validate_presence_of(:locale) }
  end
end
