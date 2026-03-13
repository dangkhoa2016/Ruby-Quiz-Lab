require 'rails_helper'

RSpec.describe TopicTranslation, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:topic) }
  end

  describe "validations" do
    subject { create(:topic_translation) } # Needed for uniqueness validation test

    it { is_expected.to validate_presence_of(:locale) }
    it { is_expected.to validate_inclusion_of(:locale).in_array(%w[vi en ja]) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:locale).scoped_to(:topic_id) }
  end
end
