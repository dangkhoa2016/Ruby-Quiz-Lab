require "rails_helper"

RSpec.describe "User quizzes", type: :request do
  let(:topic) { create(:topic, :with_translations) }

  def create_published_questions(topic:, count:, level: :easy)
    count.times do
      question = create(:question, :with_translations, topic: topic, level: level, status: :published)
      create(:answer, :with_translations, :correct, question: question)
      create_list(:answer, 3, :with_translations, question: question)
    end
  end

  def create_quiz_from_builder(topic:, level:, num_questions:)
    post user_quizzes_path, params: {
      quiz: {
        topic_id: topic.id,
        level: level,
        num_questions: num_questions
      }
    }

    Quiz.order(:id).last
  end

  describe "GET /user/quizzes/new" do
    it "redirects guests to the student sign in page" do
      get new_user_quiz_path

      expect(response).to redirect_to(new_student_session_path)
    end

    it "allows signed-in students to open the quiz builder" do
      student = create(:user)

      sign_in student, scope: :student
      get new_user_quiz_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("user.quizzes.new_title"))
      expect(response.body).not_to include(I18n.t("home.index.badge_student"))
      expect(response.body).not_to include(I18n.t("home.index.badge_admin"))
      expect(response.body).to include(I18n.t("user.nav.new_quiz"))
      expect(response.body).to include(I18n.t("user.nav.history"))
    end

    it "allows signed-in admins to open the quiz builder" do
      admin = create(:user, :admin)

      sign_in admin, scope: :user
      get new_user_quiz_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("user.quizzes.intro_badge_admin"))
    end

    it "shows available question counts next to each topic" do
      student = create(:user)
      counted_topic = create(:topic)
      empty_topic = create(:topic)

      create_published_questions(topic: counted_topic, count: 2)

      ineligible_question = create(:question, :with_translations, topic: counted_topic, status: :published)
      create(:answer, :with_translations, :correct, question: ineligible_question)
      create_list(:answer, 2, :with_translations, question: ineligible_question)
      create(:answer, :with_translations, question: ineligible_question, status: :inactive)

      sign_in student, scope: :student
      get new_user_quiz_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("#{counted_topic.name_for(I18n.locale)} (2)")
      expect(response.body).to include("#{empty_topic.name_for(I18n.locale)} (0)")
    end
  end

  describe "POST /user/quizzes" do
    it "creates a quiz for a signed-in admin and leads to the result page" do
      admin = create(:user, :admin, preferred_locale: "vi")
      create_published_questions(topic: topic, count: 5)

      sign_in admin, scope: :user

      expect do
        post user_quizzes_path, params: {
          quiz: {
            topic_id: topic.id,
            level: "easy",
            num_questions: 5
          }
        }
      end.to change(Quiz, :count).by(1)

      quiz = Quiz.order(:id).last
      expect(quiz.user).to eq(admin)
      expect(response).to redirect_to(user_quiz_path(quiz))

      answers = quiz.quiz_questions.order(:position).each_with_object({}) do |quiz_question, memo|
        memo[quiz_question.id.to_s] = quiz_question.correct_answer_id
      end

      post submit_user_quiz_path(quiz), params: { answers: answers }

      expect(response).to redirect_to(result_user_quiz_path(quiz))

      follow_redirect!
      expect(response.body).to include(I18n.t("user.quizzes.result_title"))
      expect(response.body).to include("5/5")
    end

    it "stores multilingual snapshot content and uses the quiz actor preferred locale" do
      student = create(:user, preferred_locale: "ja")
      create_published_questions(topic: topic, count: 5)

      sign_in student, scope: :student

      I18n.with_locale(:en) do
        post user_quizzes_path, params: {
          quiz: {
            topic_id: topic.id,
            level: "easy",
            num_questions: 5
          }
        }
      end

      quiz = Quiz.order(:id).last
      first_quiz_question = quiz.quiz_questions.order(:position).first
      localized_content = first_quiz_question.question_snapshot.fetch("localized_content")

      expect(response).to redirect_to(user_quiz_path(quiz))
      expect(quiz.locale).to eq("ja")
      expect(localized_content.keys).to include("vi", "en", "ja")
      expect(localized_content.dig("ja", "title")).to eq("日本語の問題タイトル")
      expect(localized_content.dig("ja", "description")).to eq("日本語の問題説明です。")
      expect(localized_content.dig("ja", "text")).to eq("日本の質問ですか？")
      expect(localized_content.dig("ja", "explanation")).to eq("日本語で正解を説明します。")
      expect(localized_content.dig("ja", "answers").size).to eq(4)
      expect(localized_content.dig("ja", "answers").all? { |answer| answer["text"].present? }).to be(true)
      expect(first_quiz_question.question_snapshot["title"]).to eq(localized_content.dig("ja", "title"))
    end

    it "renders the quiz layout flash card after creating a quiz" do
      student = create(:user)
      create_published_questions(topic: topic, count: 5)

      sign_in student, scope: :student

      post user_quizzes_path, params: {
        quiz: {
          topic_id: topic.id,
          level: "easy",
          num_questions: 5
        }
      }

      expect(response).to redirect_to(user_quiz_path(Quiz.order(:id).last))

      follow_redirect!

      expect(response.body).to include(I18n.t("shared.flash.notice_title"))
      expect(response.body).to include(I18n.t("user.quizzes.created_notice"))
      expect(response.body).to include(I18n.t("user.nav.new_quiz"))
      expect(response.body).to include(I18n.t("user.nav.history"))
    end
  end

  describe "GET /user/quizzes/:id" do
    it "renders the quiz taking page with the updated light/dark mode classes" do
      student = create(:user)
      create_published_questions(topic: topic, count: 5)

      sign_in student, scope: :student
      quiz = create_quiz_from_builder(topic: topic, level: "easy", num_questions: 5)

      get user_quiz_path(quiz)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("user.quizzes.show_title"))
      expect(response.body).to include(I18n.t("user.quizzes.translation_panel_title"))
      expect(response.body).to include("dark:bg-slate-900/80")
      expect(response.body).to include("dark:bg-slate-900/85")
      expect(response.body).to include("dark:bg-slate-800/75")
      expect(response.body).to include(I18n.t("user.nav.new_quiz"))
      expect(response.body).to include(I18n.t("user.nav.history"))
    end
  end

  describe "GET /user/quizzes/:id/result" do
    it "renders the result page with the updated review layout classes" do
      student = create(:user)
      create_published_questions(topic: topic, count: 5)

      sign_in student, scope: :student
      quiz = create_quiz_from_builder(topic: topic, level: "easy", num_questions: 5)

      answers = quiz.quiz_questions.order(:position).each_with_object({}) do |quiz_question, memo|
        memo[quiz_question.id.to_s] = quiz_question.correct_answer_id
      end

      post submit_user_quiz_path(quiz), params: { answers: answers }
      get result_user_quiz_path(quiz)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("user.quizzes.result_title"))
      expect(response.body).to include("5/5")
      expect(response.body).to include("dark:bg-emerald-950/25")
      expect(response.body).to include("dark:bg-slate-900/85")
      expect(response.body).to include("dark:hover:bg-slate-700")
      expect(response.body).to include(I18n.t("user.quizzes.correct"))
    end
  end
end