module UiHelper
  UI_BUTTON_VARIANTS = %i[primary secondary danger ghost].freeze

  def ui_class(base_class, extra: nil)
    class_names(base_class, extra)
  end

  def ui_label_class(extra = nil)
    class_names(
      "block text-sm font-semibold text-gray-800 dark:text-gray-200 mb-2",
      extra
    )
  end

  def ui_help_text_class(extra = nil)
    class_names("text-sm text-gray-500 dark:text-gray-400 mt-2", extra)
  end

  def ui_error_text_class(extra = nil)
    class_names("text-sm text-red-600 dark:text-red-400 mt-2", extra)
  end

  def ui_input_class(extra = nil)
    class_names(
      "block w-full rounded-xl border border-gray-300 px-4 py-3 text-gray-900 shadow-sm bg-white focus:border-indigo-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 sm:text-sm transition-colors",
      "dark:bg-gray-800 dark:border-gray-700 dark:text-gray-100 dark:focus:border-indigo-400 dark:focus:ring-indigo-400",
      extra
    )
  end

  def ui_textarea_class(extra = nil)
    ui_input_class(extra)
  end

  def ui_input_underline_class(extra = nil)
    class_names(
      "mt-1 block w-full rounded-md border border-gray-300 px-3 py-2 text-gray-900 shadow-sm focus:border-indigo-500 focus:outline-none focus:ring-1 focus:ring-indigo-500 sm:text-sm transition-colors",
      "dark:bg-gray-800 dark:border-gray-700 dark:text-gray-100 dark:focus:border-indigo-400 dark:focus:ring-indigo-400",
      extra
    )
  end

  def ui_select_class(extra = nil)
    class_names(
      "appearance-none block w-full rounded-xl border border-gray-300 px-4 py-3 pr-10 text-gray-900 shadow-sm bg-white focus:border-indigo-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 sm:text-sm transition-colors",
      "dark:bg-gray-800 dark:border-gray-700 dark:text-gray-100 dark:focus:border-indigo-400 dark:focus:ring-indigo-400",
      extra
    )
  end

  def ui_checkbox_class(extra = nil)
    class_names(
      "h-4 w-4 rounded border-gray-300 text-indigo-600 focus:ring-indigo-500 dark:border-gray-600 dark:bg-gray-700 dark:checked:bg-indigo-500 dark:checked:border-indigo-500 dark:focus:ring-indigo-400 dark:focus:ring-offset-gray-900 transition-colors",
      extra
    )
  end

  def ui_radio_class(extra = nil)
    class_names(
      "h-4 w-4 rounded-full border-gray-300 text-indigo-600 focus:ring-indigo-500 dark:border-gray-600 dark:bg-gray-700 dark:checked:bg-indigo-500 dark:checked:border-indigo-500 dark:focus:ring-indigo-400 dark:focus:ring-offset-gray-900 transition-colors",
      extra
    )
  end

  def ui_button_class(variant = :primary, extra: nil)
    variant_key = variant.to_sym
    unless UI_BUTTON_VARIANTS.include?(variant_key)
      raise ArgumentError, "Unknown button variant: #{variant}. Allowed: #{UI_BUTTON_VARIANTS.join(', ')}"
    end

    base_classes = "inline-flex items-center justify-center px-4 py-2 rounded-lg text-sm font-medium transition-colors shadow-sm focus:outline-none cursor-pointer"

    variant_classes = case variant_key
    when :primary
      "bg-indigo-600 hover:bg-indigo-700 text-white dark:bg-indigo-500 dark:hover:bg-indigo-600 focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 dark:focus:ring-offset-gray-900"
    when :secondary
      "bg-white hover:bg-gray-50 text-gray-700 border border-gray-300 dark:bg-gray-800 dark:hover:bg-gray-700 dark:text-gray-300 dark:border-gray-600 focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 dark:focus:ring-offset-gray-900"
    when :danger
      "bg-red-600 hover:bg-red-700 text-white dark:bg-red-500 dark:hover:bg-red-600 focus:ring-2 focus:ring-offset-2 focus:ring-red-500 dark:focus:ring-offset-gray-900"
    when :ghost
      "bg-transparent hover:bg-gray-100 text-gray-600 dark:text-gray-400 dark:hover:bg-gray-800 shadow-none border-none focus:ring-2 focus:ring-offset-2 focus:ring-gray-500 dark:focus:ring-offset-gray-900"
    end

    class_names(base_classes, variant_classes, extra)
  end
end
