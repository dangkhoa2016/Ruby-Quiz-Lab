namespace :i18n do
  desc "Check the synchronization of i18n keys across all languages. Usage: rake i18n:check[vi]"
  task :check, [:locale] => :environment do |t, args|
    require 'yaml'
    
    # Default to 'en' if no argument is passed (Mặc định 'en' nếu không truyền tham số)
    output_locale = args[:locale] || 'en'
    is_vi = (output_locale == 'vi')

    def flatten_hash(hash, prefix = '', result = {})
      return result unless hash.is_a?(Hash)
      hash.each do |key, value|
        new_prefix = prefix.empty? ? key.to_s : "#{prefix}.#{key}"
        if value.is_a?(Hash)
          flatten_hash(value, new_prefix, result)
        else
          result[new_prefix] = value
        end
      end
      result
    end

    # Use all available locales automatically instead of hardcoding (Sử dụng tất cả ngôn ngữ hiện có thay vì hardcode)
    locales = I18n.available_locales
    files = {}

    locales.each do |lang|
      file_path = Rails.root.join("config/locales/#{lang}.yml")
      if File.exist?(file_path)
        files[lang] = YAML.load_file(file_path)[lang.to_s]
      else
        puts is_vi ? "Cảnh báo: Không tìm thấy tệp #{file_path}" : "Warning: Cannot find file #{file_path}"
        files[lang] = {}
      end
    end

    keys = {}
    files.each do |lang, content|
      keys[lang] = flatten_hash(content || {}).keys.sort
    end

    all_keys = keys.values.flatten.uniq.sort

    puts is_vi ? "⏳ Bắt đầu kiểm tra cấu trúc key i18n..." : "⏳ Starting to check i18n key structure..."
    missing = false

    all_keys.each do |key|
      missing_in = []
      locales.each do |lang|
        unless keys[lang].include?(key)
          missing_in << lang
        end
      end
      
      if missing_in.any?
        missing = true
        error_msg = is_vi ? "❌ Key '#{key}' đang bị thiếu ở: " : "❌ Key '#{key}' is missing in: "
        puts "#{error_msg}#{missing_in.join(', ')}"
      end
    end

    if missing
      abort(is_vi ? "⚠️  Kiểm tra thất bại. Các tệp i18n chưa đồng bộ!" : "⚠️  Check failed. i18n files are not synchronized!")
    else
      success_msg = is_vi ? "✅ Tuyệt vời! Tất cả các tệp ngôn ngữ (#{locales.join(', ')}) đều đồng bộ hoàn toàn." : "✅ Excellent! All language files (#{locales.join(', ')}) are fully synchronized."
      puts success_msg
    end
  end
end
