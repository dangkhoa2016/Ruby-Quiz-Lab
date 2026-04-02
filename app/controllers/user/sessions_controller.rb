class User::SessionsController < Devise::SessionsController
  layout 'application'

  def create
    if blank_sign_in_fields?
      self.resource = resource_class.new(email: sign_in_params[:email])
      resource.errors.add(:email, :blank) if sign_in_params[:email].blank?
      resource.errors.add(:password, :blank) if sign_in_params[:password].blank?
      flash.now[:alert] = I18n.t("user.auth.sign_in_missing_fields")
      clean_up_passwords(resource)
      render :new, status: :unprocessable_entity
      return
    end

    super
  end

  protected

  def after_sign_in_path_for(resource)
    user_root_path
  end

  def after_sign_out_path_for(resource_or_scope)
    new_student_session_path(locale: Current.locale.presence || I18n.locale)
  end

  private

  def blank_sign_in_fields?
    sign_in_params[:email].blank? || sign_in_params[:password].blank?
  end
end
