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
      I18n.with_locale(:vi) do
        expect(answer.text).to eq("Random Vietnamese Answer")
      end

      I18n.with_locale(:ja) do
        expect(answer.text).to eq("答えはランダムです")
      end
    end
  end

  describe "#text_for" do
    let(:answer) { create(:answer, :with_translations) }

    it "returns localized text" do
      expect(answer.text_for(:vi)).to eq("Random Vietnamese Answer")
      expect(answer.text_for(:ja)).to eq("答えはランダムです")
    end

    it "uses preloaded translations without Mobility lookup" do
      preloaded_answer = Answer.includes(:translations).find(answer.id)

      expect(Mobility).not_to receive(:with_locale)
      expect(preloaded_answer.text_for(:vi)).to eq("Random Vietnamese Answer")
    end
  end
end
