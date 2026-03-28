class User::RegistrationsController < Devise::RegistrationsController
  layout "application"

  def create
    build_resource(sign_up_params)
    resource.role = :student
    resource.status ||= :active
    resource.preferred_locale ||= I18n.locale.to_s
    resource.save
    yield resource if block_given?

    if resource.persisted?
      if resource.active_for_authentication?
        set_flash_message! :notice, :signed_up
        sign_up(resource_name, resource)
        respond_with resource, location: after_sign_up_path_for(resource)
      else
        set_flash_message! :notice, :signed_up_but_inactive
        expire_data_after_sign_in!
        respond_with resource, location: after_inactive_sign_up_path_for(resource)
      end
    else
      clean_up_passwords resource
      set_minimum_password_length
      respond_with resource, status: :unprocessable_entity
    end
  end

  protected

  def sign_up_params
    params.require(:student).permit(:name, :email, :password, :password_confirmation, :preferred_locale)
  end

  def account_update_params
    params.require(:student).permit(:name, :email, :password, :password_confirmation, :current_password, :preferred_locale)
  end

  def after_sign_up_path_for(_resource)
    user_root_path
  end
end