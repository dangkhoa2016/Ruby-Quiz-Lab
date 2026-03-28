class User::BaseController < ApplicationController
  before_action :authenticate_student!

  layout "user"

  helper_method :current_user

  private

  def current_user
    current_student
  end
end
