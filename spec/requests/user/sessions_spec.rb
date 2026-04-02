require "rails_helper"

RSpec.describe "User sessions", type: :request do
  describe "DELETE /user/auth/sign_out" do
    it "keeps the selected locale for the signed out flash message" do
      student = create(:user, preferred_locale: "ja")

      sign_in student, scope: :student
      get root_path(locale: :ja)

      delete destroy_student_session_path

      expect(response).to redirect_to(new_student_session_path(locale: "ja"))

      follow_redirect!

      expect(response.body).to include(I18n.t("devise.sessions.signed_out", locale: :ja))
      expect(response.body).not_to include(I18n.t("devise.sessions.signed_out", locale: :en))
    end
  end
end