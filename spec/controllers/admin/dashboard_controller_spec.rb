require 'rails_helper'

RSpec.describe Admin::DashboardController, type: :controller do
  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:user, :content_editor) }
  let(:student) { create(:user) }

  describe "GET #index" do
    context "when user is admin" do
      before do
        sign_in admin
        get :index
      end

      it "returns http success" do
        expect(response).to have_http_status(:success)
      end

      it "renders index template" do
        expect(response).to render_template(:index)
      end
      
      it "uses admin layout" do
        expect(response).to render_template(layout: "admin")
      end
    end

    context "when user is content editor" do
      before do
        sign_in editor
        get :index
      end

      it "returns http success" do
        expect(response).to have_http_status(:success)
      end
    end

    context "when user is student" do
      before do
        sign_in student
        get :index
      end

      it "redirects to root path" do
        expect(response).to redirect_to(root_path)
      end

      it "sets an alert flash message" do
        expect(flash[:alert]).to eq("You are not authorized to access this area.")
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
