require 'rails_helper'

RSpec.describe UpdateStudentStatsJob, type: :job do
  describe '#perform' do
    let(:student) { create(:user, role: :student) }

    it 'updates user stats correctly when quizzes are submitted' do
      quiz1 = create(:quiz, user: student, status: :submitted, score: 8, submitted_at: 2.days.ago)
      create(:user_answer, quiz: quiz1, question: create(:question), is_correct: true)
      create(:user_answer, quiz: quiz1, question: create(:question), is_correct: true)

      quiz2 = create(:quiz, user: student, status: :submitted, score: 6, submitted_at: 1.day.ago)
      create(:user_answer, quiz: quiz2, question: create(:question), is_correct: true)
      create(:user_answer, quiz: quiz2, question: create(:question), is_correct: false)

      UpdateStudentStatsJob.new.perform(student.id)

      stat = student.user_stat.reload
      expect(stat.total_quizzes).to eq(2)
      expect(stat.average_score).to eq(7.0) # (8 + 6) / 2
      expect(stat.accuracy).to eq(75.0) # 3 correct out of 4 total answers
      expect(stat.last_quiz_at).to be_within(1.second).of(quiz2.submitted_at)
    end

    it 'resets stats to 0 if user has no submitted quizzes' do
      create(:quiz, user: student, status: :in_progress)

      UpdateStudentStatsJob.new.perform(student.id)

      stat = student.user_stat.reload
      expect(stat.total_quizzes).to eq(0)
      expect(stat.average_score).to eq(0.0)
      expect(stat.accuracy).to eq(0.0)
      expect(stat.last_quiz_at).to be_nil
    end

    it 'does nothing if user is not a student' do
      admin = create(:user, role: :admin)
      expect {
        UpdateStudentStatsJob.new.perform(admin.id)
      }.not_to change { UserStat.count }
    end
  end
end
