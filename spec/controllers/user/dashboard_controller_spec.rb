require 'rails_helper'

RSpec.describe User::DashboardController, type: :controller do
  let(:student) { create(:user) }

  describe "GET #index" do
    context "when user is authenticated" do
      before do
        sign_in student
        get :index
      end

      it "returns http success" do
        expect(response).to have_http_status(:success)
      end

      it "renders index template" do
        expect(response).to render_template(:index)
      end

      it "uses application layout" do
        expect(response).to render_template(layout: "application")
      end
    end

    context "when user is not authenticated" do
      before { get :index }

      it "redirects to sign in page" do
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
