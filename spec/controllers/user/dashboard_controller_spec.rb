require 'rails_helper'

RSpec.describe User::DashboardController, type: :controller do
  render_views

  let(:student) { create(:user) }

  before do
    @request.env["devise.mapping"] = Devise.mappings[:student]
  end

  describe "GET #index" do
    context "when user is authenticated" do
      before do
        create(:user_stat, user: student, total_quizzes: 7, average_score: 8.25, accuracy: 84.5)
        sign_in student, scope: :student
        get :index
      end

      it "returns http success" do
        expect(response).to have_http_status(:success)
      end

      it "renders index template" do
        expect(response).to render_template(:index)
      end

      it "uses user layout" do
        expect(response).to render_template(layout: "user")
      end

      it "assigns dashboard stats" do
        expect(assigns(:total_quizzes)).to eq(7)
        expect(assigns(:average_score)).to eq(8.25)
        expect(assigns(:accuracy)).to eq(84.5)
      end

      it "shows dashboard content" do
        expect(response.body).to include(I18n.t("user.dashboard.greeting", name: student.name))
        expect(response.body).to include(I18n.t("user.stats.total_quizzes"))
      end
    end

    context "when user is not authenticated" do
      before { get :index }

      it "redirects to sign in page" do
        expect(response).to redirect_to(new_student_session_path)
      end
    end
  end
end
