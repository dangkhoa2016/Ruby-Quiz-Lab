require "rails_helper"

RSpec.describe "user/quizzes/show", type: :view do
  it "renders the updated light/dark mode quiz taking layout" do
    student = create(:user)
    topic = create(:topic)
    quiz = create(:quiz, user: student, topic: topic, locale: "vi", status: :in_progress, level: :easy)
    question = create(:question, :with_translations, topic: topic)
    quiz_question = create(
      :quiz_question,
      quiz: quiz,
      question: question,
      question_snapshot: build_localized_question_snapshot(
        base_title: "Vietnamese Question Title",
        en_title: "English Question Title",
        ja_title: "日本語の問題タイトル"
      )
    )

    assign(:quiz, quiz)
    assign(:quiz_questions, [quiz_question])
    assign(:remaining_seconds, 15.minutes.to_i)

    render template: "user/quizzes/show"

    expect(rendered).to include(I18n.t("user.quizzes.show_title"))
    expect(rendered).to include(I18n.t("user.quizzes.translation_panel_title"))
    expect(rendered).to include("dark:bg-slate-900/80")
    expect(rendered).to include("dark:bg-slate-900/85")
    expect(rendered).to include("dark:bg-slate-800/75")
    expect(rendered).to include("Vietnamese Question Title")
    expect(rendered).to include("Lua chon A")
    expect(rendered).to include(submit_user_quiz_path(quiz))
  end
end