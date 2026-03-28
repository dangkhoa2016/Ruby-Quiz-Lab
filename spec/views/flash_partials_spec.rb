require "rails_helper"

RSpec.describe "flash partials", type: :view do
  shared_examples "a styled flash partial" do |partial_path|
    it "renders a notice card with title, icon container, and dismiss button" do
      allow(view).to receive(:notice).and_return("Quiz created")
      allow(view).to receive(:alert).and_return(nil)

      render partial: partial_path

      expect(rendered).to include(I18n.t("shared.flash.notice_title"))
      expect(rendered).to include("Quiz created")
      expect(rendered).to include("role=\"alert\"")
      expect(rendered).to include("aria-label=\"Dismiss\"")
      expect(rendered).to include("<svg")
      expect(rendered).not_to include("fixed top-0")
    end

    it "renders an alert card with the localized alert title" do
      allow(view).to receive(:notice).and_return(nil)
      allow(view).to receive(:alert).and_return("Time expired")

      render partial: partial_path

      expect(rendered).to include(I18n.t("shared.flash.alert_title"))
      expect(rendered).to include("Time expired")
      expect(rendered).to include("role=\"alert\"")
      expect(rendered).not_to include("fixed top-0")
    end
  end

  describe "layouts/_flash_messages" do
    include_examples "a styled flash partial", "layouts/flash_messages"
  end

  describe "shared/_flash" do
    include_examples "a styled flash partial", "shared/flash"
  end
end