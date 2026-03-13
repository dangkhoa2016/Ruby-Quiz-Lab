require 'rails_helper'

RSpec.describe Question, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:topic) }
    it { is_expected.to belong_to(:created_by_user).class_name('User') }
    it { is_expected.to have_many(:answers).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:text) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:level).with_values(easy: 0, medium: 1, hard: 2) }
    it { is_expected.to define_enum_for(:status).with_values(draft: 0, published: 1, archived: 2) }
  end

  describe "nested attributes" do
    it { is_expected.to accept_nested_attributes_for(:answers).allow_destroy(true) }
  end

  describe "Mobility translations" do
    let(:question) { create(:question, :with_translations) }

    it "accesses translations correctly" do
      I18n.locale = :vi
      expect(question.text).to eq("Vietnamese Question?")

      I18n.locale = :ja
      expect(question.text).to eq("日本の質問ですか？")
    end
  end
end
