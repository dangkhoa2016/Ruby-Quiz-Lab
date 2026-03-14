require 'rails_helper'

RSpec.describe Quiz, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to belong_to(:topic).optional }
    # Associations to be added in next phases
    # it { is_expected.to have_many(:quiz_questions).dependent(:destroy) }
    # it { is_expected.to have_many(:user_answers).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:num_questions) }
    it { is_expected.to validate_numericality_of(:num_questions).is_greater_than(0).is_less_than_or_equal_to(100) }
    it { is_expected.to validate_presence_of(:locale) }
    it { is_expected.to validate_inclusion_of(:locale).in_array(%w[vi en ja]) }
    it { is_expected.to validate_presence_of(:started_at) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:level).with_values(easy: 0, medium: 1, hard: 2).with_prefix(:level) }
    it { is_expected.to define_enum_for(:status).with_values(in_progress: 0, submitted: 1, timed_out: 2) }
  end

  describe "instance methods" do
    let(:quiz) { create(:quiz) }

    describe "#timed_out?" do
      it "returns false if no time limit" do
        quiz.time_limit_seconds = nil
        expect(quiz.timed_out?).to be false
      end

      it "returns false if within time limit" do
        quiz.started_at = 1.minute.ago
        quiz.time_limit_seconds = 120 # 2 minutes
        expect(quiz.timed_out?).to be false
      end

      it "returns true if time limit exceeded" do
        quiz.started_at = 5.minutes.ago
        quiz.time_limit_seconds = 60 # 1 minute
        expect(quiz.timed_out?).to be true
      end
    end

    describe "#duration_seconds" do
      it "returns nil if not submitted" do
        expect(quiz.duration_seconds).to be_nil
      end

      it "returns correct duration if submitted" do
        quiz.started_at = 10.minutes.ago
        quiz.submitted_at = 5.minutes.ago
        expect(quiz.duration_seconds).to be_within(1).of(300) # 5 minutes = 300s
      end
    end

    describe "#percentage" do
      it "returns 0" do
        expect(quiz.percentage).to eq(0)
      end
    end
  end
end
