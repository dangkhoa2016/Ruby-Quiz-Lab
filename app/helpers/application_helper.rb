module ApplicationHelper
  include Pagy::Frontend
  include IconHelper

  def turbo_prefetch_enabled?
    ActiveModel::Type::Boolean.new.cast(ENV.fetch("RAILS_TURBO_PREFETCH", true))
  end

  def admin_action_key
    case action_name
    when "index"
      "list"
    when "new", "create"
      "new"
    when "edit", "update"
      "edit"
    else
      action_name
    end
  end

  def admin_action_label
    t("admin.layout.actions.#{admin_action_key}", default: action_name.humanize)
  end

  def admin_section_label
    t("admin.layout.menu.#{controller_name}", default: controller_name.humanize)
  end

  def admin_index_path_for_controller
    helper_name = "admin_#{controller_name}_path"
    return unless respond_to?(helper_name)

    public_send(helper_name)
  rescue ArgumentError
    nil
  end

  def admin_page_heading
    if controller_name == "dashboard" && action_name == "index"
      t("admin.layout.menu.dashboard")
    else
      "#{admin_section_label} - #{admin_action_label}"
    end
  end

  def admin_current_heading
    return content_for(:page_heading) if content_for?(:page_heading)
    return content_for(:page_title) if content_for?(:page_title)

    admin_page_heading
  end

  def admin_browser_title
    "#{admin_current_heading} | #{t("admin.layout.title")}"
  end

  def admin_breadcrumbs
    dashboard_label = t("admin.layout.menu.dashboard")
    return [] if controller_name == "dashboard" && action_name == "index"

    crumbs = [{ label: dashboard_label, path: admin_root_path }]
    section_path = admin_index_path_for_controller
    crumbs << { label: admin_section_label, path: section_path || nil }
    crumbs
  end

  def pagy_nav(pagy, id: nil, aria_label: nil, **vars)
    id = %( id="#{id}") if id
    a  = pagy_anchor(pagy)

    html = %(<nav#{id} class="pagy nav" aria-label="Pagination">)

    # First page link
    first_icon = ui_icon("chevrons-left", classes: "w-5 h-5")
    html << if pagy.page > 1
              a.(1, first_icon, aria_label: 'First page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{first_icon}</a>)
            end

    # Previous link
    prev_icon = ui_icon("chevron-left", classes: "w-5 h-5")
    html << if (p_prev = pagy.prev)
              a.(p_prev, prev_icon, aria_label: 'Previous page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{prev_icon}</a>)
            end

    # Pages
    pagy.series(**vars).each do |item|
      html << case item
              when Integer then a.(item)
              when String  then %(<a role="link" aria-disabled="true" aria-current="page" class="current">#{pagy.label_for(item)}</a>)
              when :gap    then %(<span class="gap">...</span>)
              else raise Pagy::InternalError, "expected item types: Integer, String or :gap; got #{item.inspect}"
              end
    end

    # Next link
    next_icon = ui_icon("chevron-right", classes: "w-5 h-5")
    html << if (p_next = pagy.next)
              a.(p_next, next_icon, aria_label: 'Next page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{next_icon}</a>)
            end

    # Last page link
    last_icon = ui_icon("chevrons-right", classes: "w-5 h-5")
    html << if pagy.page < pagy.last
              a.(pagy.last, last_icon, aria_label: 'Last page')
            else
              %(<a role="link" aria-disabled="true" class="disabled">#{last_icon}</a>)
            end

    html << %(</nav>)
  end

  def locale_display_name(locale)
    I18n.t("shared.language_name", locale: locale, default: locale.to_s.upcase)
  end

  def locale_flag(locale)
    I18n.t("shared.language_flag", locale: locale, default: "🌐")
  end

  def locale_badge_label(locale)
    locale.to_s.upcase
  end

  def locale_switch_path(locale)
    target_locale = locale.to_s
    query_params = (request.query_parameters || {}).merge(locale: target_locale)

    return url_for(query_params) if request.get?

    return url_for(query_params) unless devise_controller?

    case controller_name
    when "sessions"
      new_session_path(resource_name, locale: target_locale)
    when "registrations"
      new_registration_path(resource_name, locale: target_locale)
    when "passwords"
      if action_name == "update"
        token = params.dig(resource_name, :reset_password_token).presence || params[:reset_password_token].presence
        edit_password_path(resource_name, reset_password_token: token, locale: target_locale)
      else
        new_password_path(resource_name, locale: target_locale)
      end
    when "confirmations"
      new_confirmation_path(resource_name, locale: target_locale)
    when "unlocks"
      new_unlock_path(resource_name, locale: target_locale)
    else
      root_path(locale: target_locale)
    end
  rescue ActionController::UrlGenerationError, NoMethodError
    root_path(locale: target_locale)
  end

  def quiz_locale_tab_state(quiz)
    locales = I18n.available_locales.map(&:to_s)
    fallback_locale = quiz&.locale.presence || I18n.default_locale.to_s
    active_locale = locales.include?(I18n.locale.to_s) ? I18n.locale.to_s : fallback_locale.to_s

    {
      locales: locales,
      active_locale: active_locale,
      active_tab_index: locales.index(active_locale) || 0
    }
  end
end
