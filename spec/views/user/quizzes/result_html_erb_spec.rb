require "rails_helper"

RSpec.describe "user/quizzes/result", type: :view do
  it "renders the updated result review layout with dark-mode-aware classes" do
    student = create(:user)
    topic = create(:topic)
    quiz = create(:quiz, :submitted, user: student, topic: topic, locale: "vi", level: :easy, num_questions: 1, score: 1)
    question = create(:question, :with_translations, topic: topic)
    quiz_question = create(
      :quiz_question,
      quiz: quiz,
      question: question,
      question_snapshot: build_localized_question_snapshot(
        base_title: "Vietnamese Result Title",
        en_title: "English Result Title",
        ja_title: "日本語の問題タイトル"
      )
    )
    user_answer = create(:user_answer, :correct, quiz: quiz, question: question, answer_id: 102)

    assign(:quiz, quiz)
    assign(:quiz_questions, [quiz_question])
    assign(:user_answers, { question.id => user_answer })

    view.singleton_class.define_method(:quiz_return_label) { "Quay lại" }
    view.singleton_class.define_method(:quiz_return_path) { "/dashboard" }

    render template: "user/quizzes/result"

    expect(rendered).to include(I18n.t("user.quizzes.result_title"))
    expect(rendered).to include("1/1")
    expect(rendered).to include(I18n.t("user.quizzes.correct"))
    expect(rendered).to include("dark:bg-emerald-950/25")
    expect(rendered).to include("dark:bg-slate-900/85")
    expect(rendered).to include("dark:hover:bg-slate-700")
    expect(rendered).to include("Lua chon B")
    expect(rendered).to include("Quay lại")
  end
end