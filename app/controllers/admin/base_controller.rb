class Admin::BaseController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_access!

  layout "admin"

  private

  def authorize_access!
    unless current_user.admin? || current_user.content_editor?
      redirect_to root_path, alert: "You are not authorized to access this area."
    end
  end
end
