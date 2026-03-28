require 'rails_helper'

RSpec.describe Question, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:topic) }
    it { is_expected.to belong_to(:created_by_user).class_name('User') }
    it { is_expected.to have_many(:answers).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_presence_of(:description) }
    it { is_expected.to validate_presence_of(:text) }
    it { is_expected.to validate_presence_of(:explanation) }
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
      I18n.with_locale(:vi) do
        expect(question.title).to eq("Cau hoi tieng Viet")
        expect(question.description).to eq("Mo ta cau hoi bang tieng Viet.")
        expect(question.text).to eq("Vietnamese Question?")
        expect(question.explanation).to eq("Giai thich dap an dung bang tieng Viet.")
      end

      I18n.with_locale(:ja) do
        expect(question.title).to eq("日本語の問題タイトル")
        expect(question.description).to eq("日本語の問題説明です。")
        expect(question.text).to eq("日本の質問ですか？")
        expect(question.explanation).to eq("日本語で正解を説明します。")
      end
    end
  end

  describe "translated field readers" do
    let(:question) { create(:question, :with_translations) }

    it "returns localized metadata" do
      expect(question.title_for(:vi)).to eq("Cau hoi tieng Viet")
      expect(question.description_for(:ja)).to eq("日本語の問題説明です。")
      expect(question.explanation_for(:vi)).to eq("Giai thich dap an dung bang tieng Viet.")
    end
  end

  describe "#text_for" do
    let(:question) { create(:question, :with_translations) }

    it "returns localized text" do
      expect(question.text_for(:vi)).to eq("Vietnamese Question?")
      expect(question.text_for(:ja)).to eq("日本の質問ですか？")
    end

    it "uses preloaded translations without Mobility lookup" do
      preloaded_question = Question.includes(:translations).find(question.id)

      expect(Mobility).not_to receive(:with_locale)
      expect(preloaded_question.text_for(:vi)).to eq("Vietnamese Question?")
    end
  end

  describe "#publish_blockers" do
    let(:question) { build(:question, :with_translations) }

    before do
      4.times do |index|
        question.answers.build(
          text_vi: "Lua chon #{index + 1}",
          text_en: "Option #{index + 1}",
          text_ja: "選択肢 #{index + 1}",
          is_correct: index.zero?
        )
      end
    end

    it "requires translated title, description, text, and explanation" do
      question.title_ja = nil
      question.description_en = nil
      question.text_vi = nil
      question.explanation_en = nil

      expect(question.publish_blockers).to include(
        :missing_question_titles,
        :missing_question_descriptions,
        :missing_question_translations,
        :missing_question_explanations
      )
    end
  end
end
