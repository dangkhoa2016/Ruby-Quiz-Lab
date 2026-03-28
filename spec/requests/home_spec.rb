require "rails_helper"

RSpec.describe "Home", type: :request do
  describe "GET /" do
    it "renders quick links for student signup and signin" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("home.index.primary_guest"))
      expect(response.body).to include(new_student_registration_path)
      expect(response.body).to include(I18n.t("home.index.secondary_guest"))
      expect(response.body).to include(new_student_session_path)
    end

    it "shows the quiz entry CTA for signed-in admins" do
      admin = create(:user, :admin)

      sign_in admin, scope: :user
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("home.index.primary_member"))
      expect(response.body).to include(new_user_quiz_path)
      expect(response.body).to include(I18n.t("home.index.admin_note"))
    end

    it "shows the quiz entry CTA for signed-in students" do
      student = create(:user)

      sign_in student, scope: :student
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("home.index.primary_member"))
      expect(response.body).to include(user_root_path)
      expect(response.body).to include(I18n.t("home.index.student_note"))
    end
  end
end