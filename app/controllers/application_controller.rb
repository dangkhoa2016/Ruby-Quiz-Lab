class ApplicationController < ActionController::Base
  include Pagy::Backend
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # allow_browser versions: :modern
  
  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  around_action :switch_locale
  before_action :configure_permitted_parameters, if: :devise_controller?
  helper_method :toast_messages

  def add_toast(message, type: :info, title: nil, now: false)
    target = now ? flash.now : flash
    target[:toasts] ||= []
    target[:toasts] << {
      message: message.to_s,
      type: type.to_s,
      title: title.presence
    }
  end

  def toast_messages
    Array.wrap(flash[:toasts]).filter_map do |toast|
      attrs = case toast
      when String
        { message: toast, type: "info" }
      when ActionController::Parameters
        toast.to_h.symbolize_keys
      when Hash
        toast.symbolize_keys
      else
        nil
      end

      next if attrs.nil?

      message = attrs[:message].to_s
      next if message.blank?

      {
        message: message,
        type: attrs[:type].presence || "info",
        title: attrs[:title].presence
      }
    end
  end

  private

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[name preferred_locale])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[name preferred_locale])
  end

  def switch_locale(&action)
    locale = resolve_locale
    session[:locale] = locale
    cookies[:locale] = {
      value: locale.to_s,
      same_site: :lax,
      httponly: false,
      expires: 1.year.from_now
    }
    Current.locale = locale
    I18n.with_locale(locale, &action)
  ensure
    Current.reset
  end

  def resolve_locale
    locale = params[:locale].presence || session[:locale].presence || cookies[:locale].presence || current_preferred_locale || I18n.default_locale
    normalized_locale = locale.to_s.to_sym

    return normalized_locale if I18n.available_locales.include?(normalized_locale)

    I18n.default_locale
  end

  def current_preferred_locale
    current_user&.preferred_locale.presence || current_student&.preferred_locale.presence
  end
end
