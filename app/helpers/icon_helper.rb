module IconHelper
  ICONS_DIR = Rails.root.join("app/assets/icons/ui").freeze
  ICON_FILE_CACHE = {}
  ICON_FILE_CACHE_MUTEX = Mutex.new
  ICON_RENDER_CACHE = {}
  ICON_RENDER_CACHE_MUTEX = Mutex.new

  # Usage: ui_icon("home", classes: "w-5 h-5", aria_hidden: "true")
  # - In production/test, SVG files are read once and served from memory.
  # - In development, cache auto-refreshes when file mtime changes.
  def ui_icon(name, classes: nil, **options)
    icon_name = name.to_s
    base_markup = ui_icon_markup(icon_name)
    return "" if base_markup.blank?

    if Rails.env.development?
      return ui_render_icon_markup(base_markup, classes: classes, **options).html_safe
    end

    cache_key = [icon_name, classes, options.sort_by { |k, _| k.to_s }].inspect
    cached = ICON_RENDER_CACHE[cache_key]
    return cached.html_safe if cached

    ICON_RENDER_CACHE_MUTEX.synchronize do
      ICON_RENDER_CACHE[cache_key] ||= ui_render_icon_markup(base_markup, classes: classes, **options)
    end

    ICON_RENDER_CACHE[cache_key].html_safe
  rescue StandardError => e
    Rails.logger.warn("ui_icon failed for #{name}: #{e.message}")
    ""
  end

  private

  def ui_icon_markup(name)
    icon_path = ICONS_DIR.join("#{name}.svg")
    return nil unless File.exist?(icon_path)

    if Rails.env.development?
      mtime = File.mtime(icon_path).to_i
      cached = ICON_FILE_CACHE[name]
      if cached.nil? || cached[:mtime] != mtime
        ICON_FILE_CACHE_MUTEX.synchronize do
          cached = ICON_FILE_CACHE[name]
          if cached.nil? || cached[:mtime] != mtime
            ICON_FILE_CACHE[name] = { mtime: mtime, markup: File.read(icon_path) }
          end
        end
      end
    else
      ICON_FILE_CACHE_MUTEX.synchronize do
        ICON_FILE_CACHE[name] ||= { markup: File.read(icon_path) }
      end
    end

    ICON_FILE_CACHE[name][:markup]
  rescue StandardError => e
    Rails.logger.warn("ui_icon_markup failed for #{name}: #{e.message}")
    nil
  end

  def ui_render_icon_markup(base_markup, classes: nil, **options)
    return base_markup if classes.blank? && options.blank?

    fragment = Nokogiri::HTML::DocumentFragment.parse(base_markup)
    svg = fragment.at_css("svg")
    return "" unless svg

    if classes.present?
      svg["class"] = [svg["class"], classes].compact.join(" ")
    end

    options.each do |key, value|
      svg[key.to_s.tr("_", "-")] = value.to_s
    end

    fragment.to_html
  end
end
