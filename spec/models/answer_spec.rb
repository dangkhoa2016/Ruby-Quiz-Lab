require 'rails_helper'

RSpec.describe Answer, type: :model do
  subject(:answer) { build(:answer) }

  describe "associations" do
    it { is_expected.to belong_to(:question) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:text) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values(active: 0, inactive: 1) }
  end

  describe "Mobility translations" do
    let(:answer) { create(:answer, :with_translations) }

    it "accesses translations correctly" do
      I18n.locale = :vi
      expect(answer.text).to eq("Random Vietnamese Answer")

      I18n.locale = :ja
      expect(answer.text).to eq("答えはランダムです")
    end
  end
end
