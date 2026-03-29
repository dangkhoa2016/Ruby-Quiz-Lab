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
    locale = params[:locale] || session[:locale] || I18n.default_locale
    locale = locale.to_s.to_sym
    locale = I18n.default_locale unless I18n.available_locales.include?(locale)
    session[:locale] = locale
    Current.locale = locale
    I18n.with_locale(locale, &action)
  ensure
    Current.reset
  end
end
