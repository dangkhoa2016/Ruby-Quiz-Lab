# frozen_string_literal: true

# Rake task: Import topics từ JSON file vào database
#
# Usage:
#   bundle exec rake topics:import
#   bundle exec rake topics:import FILE=tmp/docs/topics_rails_notes.json
#   bundle exec rake topics:import FILE=tmp/docs/topics_rails_notes.json DRY_RUN=true
#
# Format JSON:
#   [
#     {
#       "slug": "rails-routing",
#       "status": 1,
#       "name": { "vi": "...", "en": "...", "ja": "..." }
#     }
#   ]

namespace :topics do
  desc "Import topics from JSON file. FILE=path/to/topics.json [DRY_RUN=true]"
  task import: :environment do
    file_path = ENV.fetch("FILE", Rails.root.join("tmp/docs/topics_rails_notes.json").to_s)
    dry_run   = ENV["DRY_RUN"]&.downcase == "true"

    unless File.exist?(file_path)
      puts "Error: File not found: #{file_path}"
      exit 1
    end

    topics_data = JSON.parse(File.read(file_path))

    unless topics_data.is_a?(Array)
      puts "Error: JSON must be an array of topic objects."
      exit 1
    end

    puts "Importing #{topics_data.length} topics from: #{file_path}"
    puts "[DRY_RUN mode — no changes will be saved]" if dry_run
    puts "-" * 50

    created_count = 0
    updated_count = 0
    skipped_count = 0
    error_count   = 0

    topics_data.each do |data|
      slug      = data["slug"]&.strip
      status    = data["status"] || 0
      name_vi   = data.dig("name", "vi")&.strip
      name_en   = data.dig("name", "en")&.strip
      name_ja   = data.dig("name", "ja")&.strip

      if slug.blank? || name_en.blank?
        puts "  [SKIP] Missing required 'slug' or 'name.en' — #{data.inspect[0..80]}"
        skipped_count += 1
        next
      end

      existing = Topic.find_by(slug: slug)

      if existing
        # So sánh để xem có gì thay đổi không
        current_vi = Mobility.with_locale(:vi) { existing.name }
        current_en = Mobility.with_locale(:en) { existing.name }
        current_ja = Mobility.with_locale(:ja) { existing.name }

        needs_update = (current_vi != name_vi) || (current_en != name_en) || (current_ja != name_ja) || (existing.status != status)

        unless needs_update
          puts "  [EXISTS] #{slug}"
          skipped_count += 1
          next
        end

        puts "  [UPDATE] #{slug}"
        puts "           vi: #{current_vi.inspect} → #{name_vi.inspect}" if current_vi != name_vi
        puts "           en: #{current_en.inspect} → #{name_en.inspect}" if current_en != name_en
        puts "           ja: #{current_ja.inspect} → #{name_ja.inspect}" if current_ja != name_ja

        unless dry_run
          Mobility.with_locale(:vi) { existing.name = name_vi } if name_vi.present?
          Mobility.with_locale(:en) { existing.name = name_en }
          Mobility.with_locale(:ja) { existing.name = name_ja } if name_ja.present?
          existing.status = status
          if existing.save
            updated_count += 1
          else
            puts "           ERROR: #{existing.errors.full_messages.join(', ')}"
            error_count += 1
          end
        else
          updated_count += 1
        end
      else
        puts "  [CREATE] #{slug} — #{name_en}"

        unless dry_run
          topic = Topic.new(slug: slug, status: status)
          Mobility.with_locale(:vi) { topic.name = name_vi } if name_vi.present?
          Mobility.with_locale(:en) { topic.name = name_en }
          Mobility.with_locale(:ja) { topic.name = name_ja } if name_ja.present?

          if topic.save
            created_count += 1
          else
            puts "           ERROR: #{topic.errors.full_messages.join(', ')}"
            error_count += 1
          end
        else
          created_count += 1
        end
      end
    end

    puts "-" * 50
    puts "Done#{dry_run ? ' (DRY RUN)' : ''}!"
    puts "  Created : #{created_count}"
    puts "  Updated : #{updated_count}"
    puts "  Skipped : #{skipped_count} (already up-to-date)"
    puts "  Errors  : #{error_count}"
    puts "  Total   : #{Topic.count} topics in DB" unless dry_run
  end

  desc "List all topics in the database"
  task list: :environment do
    topics = Topic.includes(:translations).order(:slug)
    puts "Total: #{topics.count} topics\n\n"
    puts format("%-40s %-8s %-30s %-30s", "SLUG", "STATUS", "EN", "VI")
    puts "-" * 115
    topics.each do |t|
      en_name = Mobility.with_locale(:en) { t.name }.to_s
      vi_name = Mobility.with_locale(:vi) { t.name }.to_s
      status  = t.status == 1 ? "active" : "draft"
      puts format("%-40s %-8s %-30s %-30s", t.slug, status, en_name[0..29], vi_name[0..29])
    end
  end
end
