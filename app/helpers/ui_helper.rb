module UiHelper
  UI_BUTTON_VARIANTS = %i[primary secondary danger ghost].freeze

  def ui_class(base_class, extra: nil)
    class_names(base_class, extra)
  end

  def ui_label_class(extra = nil)
    ui_class("ui-label", extra: extra)
  end

  def ui_help_text_class(extra = nil)
    ui_class("ui-help-text", extra: extra)
  end

  def ui_error_text_class(extra = nil)
    ui_class("ui-error-text", extra: extra)
  end

  def ui_input_class(extra = nil)
    ui_class("ui-input", extra: extra)
  end

  def ui_textarea_class(extra = nil)
    ui_class("ui-textarea", extra: extra)
  end

  def ui_input_underline_class(extra = nil)
    class_names(
      "mt-1 block w-full rounded-md border border-gray-300 px-3 py-2 text-gray-900 shadow-sm focus:border-indigo-500 focus:outline-none focus:ring-1 focus:ring-indigo-500 sm:text-sm",
      extra
    )
  end

  def ui_select_class(extra = nil)
    ui_class("ui-select", extra: extra)
  end

  def ui_checkbox_class(extra = nil)
    ui_class("ui-checkbox", extra: extra)
  end

  def ui_radio_class(extra = nil)
    ui_class("ui-radio", extra: extra)
  end

  def ui_button_class(variant = :primary, extra: nil)
    variant_key = variant.to_sym
    unless UI_BUTTON_VARIANTS.include?(variant_key)
      raise ArgumentError, "Unknown button variant: #{variant}. Allowed: #{UI_BUTTON_VARIANTS.join(', ')}"
    end

    class_names("ui-btn", "ui-btn-#{variant_key}", extra)
  end
end
