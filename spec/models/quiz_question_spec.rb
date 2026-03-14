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
end
