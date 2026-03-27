# frozen_string_literal: true

# Rake task: Import questions từ CSV/JSON file vào database
#
# Usage:
#   bundle exec rake questions:import FILE=tmp/docs/questions.json
#   bundle exec rake questions:import FILE=tmp/docs/questions.csv
#   bundle exec rake questions:import FILE=tmp/docs/questions.json ADMIN_EMAIL=admin@rubyquiz.com
#   bundle exec rake questions:import FILE=tmp/docs/questions.json ADMIN_ID=1 LOCALE=vi
#   bundle exec rake questions:import FILE=tmp/docs/questions.csv FORMAT=csv

namespace :questions do
  desc "Import questions from CSV/JSON. FILE=path/to/questions.[json|csv] [ADMIN_EMAIL=email] [ADMIN_ID=id] [FORMAT=json|csv] [LOCALE=vi]"
  task import: :environment do
    file_path = ENV["FILE"]&.strip

    if file_path.blank?
      puts "Error: Missing FILE. Example: bundle exec rake questions:import FILE=tmp/docs/questions.json"
      exit 1
    end

    unless File.exist?(file_path)
      puts "Error: File not found: #{file_path}"
      exit 1
    end

    format = ENV["FORMAT"]&.strip&.downcase
    format = File.extname(file_path).delete(".").downcase if format.blank?

    unless %w[csv json].include?(format)
      puts "Error: Unsupported format '#{format}'. Supported formats: csv, json"
      exit 1
    end

    admin = if ENV["ADMIN_ID"].present?
      User.find_by(id: ENV["ADMIN_ID"])
    elsif ENV["ADMIN_EMAIL"].present?
      User.find_by(email: ENV["ADMIN_EMAIL"])
    else
      User.where(role: [:admin, :content_editor]).order(:id).first
    end

    if admin.blank?
      puts "Error: Could not resolve admin user. Pass ADMIN_EMAIL=... or ADMIN_ID=..."
      exit 1
    end

    unless admin.admin? || admin.content_editor?
      puts "Error: User #{admin.email} does not have permission to import questions"
      exit 1
    end

    locale = ENV["LOCALE"]&.strip&.presence || admin.preferred_locale.presence || I18n.locale.to_s
    locale = locale.to_sym

    unless I18n.available_locales.include?(locale)
      puts "Error: Unsupported locale '#{locale}'. Available locales: #{I18n.available_locales.join(', ')}"
      exit 1
    end

    puts "Importing questions from: #{file_path}"
    puts "Format: #{format}"
    puts "Admin: #{admin.email} (#{admin.role})"
    puts "Locale: #{locale}"
    puts "-" * 50

    result = I18n.with_locale(locale) do
      ImportQuestionsService.call(file_path, format, admin, cleanup_file: false)
    end

    if result.errors.any?
      puts "Import failed. No questions were saved."
      puts "Errors: #{result.errors.size}"
      puts "-" * 50

      result.errors.first(20).each do |error|
        messages = Array(error[:messages]).join(" | ")
        puts "Row #{error[:row]}: #{messages}"
      end

      remaining_errors = result.errors.size - 20
      puts "... and #{remaining_errors} more errors" if remaining_errors.positive?
      exit 1
    end

    puts "Import completed successfully."
    puts "Questions created: #{result.success_count}"
  rescue StandardError => e
    puts "Import failed: #{e.message}"
    exit 1
  ensure
    Current.reset
  end
end