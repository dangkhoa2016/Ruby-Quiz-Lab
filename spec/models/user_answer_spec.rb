require 'rails_helper'

RSpec.describe UserAnswer, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:quiz) }
    it { is_expected.to belong_to(:question) }
  end

  describe "validations" do
    subject { create(:user_answer) } # build first to test uniqueness

    it { is_expected.to validate_uniqueness_of(:quiz_id).scoped_to(:question_id) }
  end

  describe "scopes" do
    let(:quiz) { create(:quiz) }
    let(:question1) { create(:question) }
    let(:question2) { create(:question) }
    let(:question3) { create(:question) }

    let!(:correct_answer) { create(:user_answer, :correct, quiz: quiz, question: question1) }
    let!(:incorrect_answer) { create(:user_answer, quiz: quiz, question: question2) }
    let!(:skipped_answer) { create(:user_answer, :skipped, quiz: quiz, question: question3) }

    it ".correct returns only correct answers" do
      expect(UserAnswer.correct).to include(correct_answer)
      expect(UserAnswer.correct).not_to include(incorrect_answer, skipped_answer)
    end

    it ".incorrect returns only incorrect answers" do
      expect(UserAnswer.incorrect).to include(incorrect_answer, skipped_answer)
      expect(UserAnswer.incorrect).not_to include(correct_answer)
    end

    it ".skipped returns only answers with nil answer_id" do
      expect(UserAnswer.skipped).to include(skipped_answer)
      expect(UserAnswer.skipped).not_to include(correct_answer, incorrect_answer)
    end
  end
end
