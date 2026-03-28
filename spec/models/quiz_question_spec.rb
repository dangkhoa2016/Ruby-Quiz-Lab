require 'rails_helper'

RSpec.describe QuizQuestion, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:quiz) }
    it { is_expected.to belong_to(:question) }
  end

  describe "validations" do
    subject { create(:quiz_question) } # build first to test uniqueness

    it { is_expected.to validate_presence_of(:position) }
    it { is_expected.to validate_numericality_of(:position).is_greater_than(0) }
    it { is_expected.to validate_uniqueness_of(:position).scoped_to(:quiz_id) }
  end

  describe "instance methods" do
    let(:quiz_question) { create(:quiz_question) }

    it "#snapshot_text returns the question text from JSON" do
      expect(quiz_question.snapshot_text).to be_a(String)
      expect(quiz_question.snapshot_text).to eq(quiz_question.question_snapshot["text"])
    end

    it "#snapshot_answers returns the answers from JSON" do
      expect(quiz_question.snapshot_answers).to be_an(Array)
      expect(quiz_question.snapshot_answers.length).to eq(4)
      expect(quiz_question.snapshot_answers.first["text"]).to eq("A")
    end

    it "#correct_answer_id returns the correct answer ID from JSON" do
      expect(quiz_question.correct_answer_id).to eq(2)
    end
  end

  describe "localized snapshot accessors" do
    let(:topic) { create(:topic, :with_translations) }
    let(:question) { create(:question, :with_translations, topic: topic) }
    let(:quiz) { create(:quiz, topic: topic, locale: "vi") }

    let!(:answer_one) { create(:answer, :with_translations, question: question) }
    let!(:answer_two) { create(:answer, :with_translations, :correct, question: question) }
    let!(:answer_three) { create(:answer, :with_translations, question: question) }
    let!(:answer_four) { create(:answer, :with_translations, question: question) }

    before do
      {
        answer_one => { vi: "Lua chon A", en: "Choice A", ja: "選択肢A" },
        answer_two => { vi: "Lua chon B", en: "Choice B", ja: "選択肢B" },
        answer_three => { vi: "Lua chon C", en: "Choice C", ja: "選択肢C" },
        answer_four => { vi: "Lua chon D", en: "Choice D", ja: "選択肢D" }
      }.each do |answer, translations|
        translations.each do |locale, value|
          Mobility.with_locale(locale) { answer.update!(text: value) }
        end
      end
    end

    it "returns localized snapshot content when multilingual snapshot data is present" do
      quiz_question = create(
        :quiz_question,
        quiz: quiz,
        question: question,
        question_snapshot: {
          "title" => "Cau hoi tieng Viet",
          "description" => "Mo ta cau hoi bang tieng Viet.",
          "text" => "Vietnamese Question?",
          "explanation" => "Giai thich dap an dung bang tieng Viet.",
          "answers" => [{ "id" => answer_one.id, "text" => "Lua chon A" }],
          "localized_content" => {
            "vi" => {
              "title" => "Cau hoi tieng Viet",
              "description" => "Mo ta cau hoi bang tieng Viet.",
              "text" => "Vietnamese Question?",
              "explanation" => "Giai thich dap an dung bang tieng Viet.",
              "answers" => [{ "id" => answer_one.id, "text" => "Lua chon A" }]
            },
            "ja" => {
              "title" => "日本語の問題タイトル",
              "description" => "日本語の問題説明です。",
              "text" => "日本の質問ですか？",
              "explanation" => "日本語で正解を説明します。",
              "answers" => [{ "id" => answer_one.id, "text" => "選択肢A" }]
            }
          },
          "correct_answer_id" => answer_two.id
        }
      )

      expect(quiz_question.snapshot_title_for("ja")).to eq("日本語の問題タイトル")
      expect(quiz_question.snapshot_explanation_for("ja")).to eq("日本語で正解を説明します。")
      expect(quiz_question.snapshot_answers_for("ja")).to eq([{ "id" => answer_one.id, "text" => "選択肢A" }])
    end

    it "falls back to question and answer translations for older single-locale snapshots" do
      quiz_question = create(
        :quiz_question,
        quiz: quiz,
        question: question,
        question_snapshot: {
          "title" => "Cau hoi tieng Viet",
          "description" => "Mo ta cau hoi bang tieng Viet.",
          "text" => "Vietnamese Question?",
          "explanation" => "Giai thich dap an dung bang tieng Viet.",
          "answers" => [
            { "id" => answer_three.id, "text" => "Lua chon C" },
            { "id" => answer_two.id, "text" => "Lua chon B" },
            { "id" => answer_one.id, "text" => "Lua chon A" },
            { "id" => answer_four.id, "text" => "Lua chon D" }
          ],
          "correct_answer_id" => answer_two.id
        }
      )

      expect(quiz_question.snapshot_title_for("ja")).to eq("日本語の問題タイトル")
      expect(quiz_question.snapshot_description_for("ja")).to eq("日本語の問題説明です。")
      expect(quiz_question.snapshot_text_for("ja")).to eq("日本の質問ですか？")
      expect(quiz_question.snapshot_explanation_for("ja")).to eq("日本語で正解を説明します。")
      expect(quiz_question.snapshot_answers_for("ja")).to eq([
        { "id" => answer_three.id, "text" => "選択肢C" },
        { "id" => answer_two.id, "text" => "選択肢B" },
        { "id" => answer_one.id, "text" => "選択肢A" },
        { "id" => answer_four.id, "text" => "選択肢D" }
      ])
    end
  end
end
