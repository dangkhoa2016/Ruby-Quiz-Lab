class Admin::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin!

  layout 'admin'

  private

  def require_admin!
    unless current_user && (current_user.admin? || current_user.content_editor?)
      redirect_to root_path, alert: I18n.t("admin.access_denied")
    end
  end
end
