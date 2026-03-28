require "rails_helper"

RSpec.describe "User registrations", type: :request do
  describe "GET /user/auth/sign_up" do
    it "renders the student sign up page" do
      get new_student_registration_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("user.auth.sign_up_title"))
    end
  end

  describe "POST /user/auth" do
    it "creates a student account and redirects to the dashboard" do
      expect do
        post student_registration_path, params: {
          student: {
            name: "Test Student",
            email: "student@example.com",
            password: "password123",
            password_confirmation: "password123",
            preferred_locale: "vi"
          }
        }
      end.to change(User, :count).by(1)

      user = User.order(:id).last
      expect(user.name).to eq("Test Student")
      expect(user).to be_student
      expect(user).to be_active
      expect(response).to redirect_to(user_root_path)
      follow_redirect!
      expect(response.body).to include(I18n.t("user.dashboard.greeting", name: "Test Student"))
    end

    it "ignores attempts to self-register as admin or content editor" do
      post student_registration_path, params: {
        student: {
          name: "Escalation Attempt",
          email: "locked@example.com",
          password: "password123",
          password_confirmation: "password123",
          preferred_locale: "en",
          role: "admin",
          status: "banned"
        }
      }

      user = User.find_by!(email: "locked@example.com")
      expect(user).to be_student
      expect(user).to be_active
    end

    it "does not create a user when required fields are missing" do
      expect do
        post student_registration_path, params: {
          student: {
            name: "",
            email: "invalid@example.com",
            password: "password123",
            password_confirmation: "password123"
          }
        }
      end.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t("errors.messages.blank"))
    end
  end
end