class ImportQuestionsService
  Result = Struct.new(:success_count, :errors, keyword_init: true)

  def self.call(file_path, format, admin)
    new(file_path, format, admin).call
  end

  def initialize(file_path, format, admin)
    @file_path = file_path
    @format    = format
    @admin     = admin
  end

  def call
    rows = parse_file
    success_count = 0
    errors = []

    ActiveRecord::Base.transaction do
      rows.each_with_index do |row, idx|
        row_number = row_number_for(idx)

        begin
          question = build_question(row)
          if question.save
            success_count += 1
          else
            errors << { row: row_number, messages: question.errors.full_messages }
          end
        rescue StandardError => e
          errors << { row: row_number, messages: [e.message] }
        end
      end
      raise ActiveRecord::Rollback if errors.any?
    end

    Result.new(success_count: success_count, errors: errors)
  ensure
    File.delete(@file_path) if File.exist?(@file_path)
  end

  private

  def parse_file
    case @format
    when "csv" then parse_csv
    when "json" then parse_json
    else raise ArgumentError, "Unsupported format: #{@format}"
    end
  end

  def parse_csv
    require "csv"
    CSV.read(@file_path, headers: true, encoding: "UTF-8").map do |row|
      {
        "topic_slug" => row["topic_slug"],
        "level"      => row["level"],
        "text"       => { "vi" => row["text_vi"], "en" => row["text_en"], "ja" => row["text_ja"] },
        "answers"    => (1..4).map do |i|
          {
            "id"      => i,
            "text"    => { "vi" => row["answer#{i}_vi"], "en" => row["answer#{i}_en"], "ja" => row["answer#{i}_ja"] },
            "correct" => row["answer#{i}_correct"]&.downcase == "true"
          }
        end
      }
    end
  end

  def parse_json
    JSON.parse(File.read(@file_path))
  end

  def build_question(row)
    topic = Topic.find_by(slug: row["topic_slug"])
    if topic.nil?
      slug = row["topic_slug"].presence || "(blank)"
      raise ArgumentError, I18n.t("admin.question.messages.import_topic_not_found", slug: slug)
    end

    question_text = normalized_text(row["text"])

    answers_attributes = (row["answers"] || []).map do |ans|
      answer_text = normalized_text(ans["text"])
      {
        text_vi:    answer_text["vi"],
        text_en:    answer_text["en"],
        text_ja:    answer_text["ja"],
        is_correct: ans["correct"]
      }
    end

    Question.new(
      topic:              topic,
      level:              row["level"],
      text_vi:            question_text["vi"],
      text_en:            question_text["en"],
      text_ja:            question_text["ja"],
      answers_attributes: answers_attributes,
      status:             :draft,
      created_by_user:    @admin
    )
  end

  def row_number_for(index)
    @format == "csv" ? index + 2 : index + 1
  end

  def normalized_text(text_hash)
    text_hash ||= {}

    vi = text_hash["vi"] || text_hash[:vi]
    en = text_hash["en"] || text_hash[:en]
    ja = text_hash["ja"] || text_hash[:ja]

    fallback = vi.presence || en.presence || ja.presence

    {
      "vi" => vi.presence || fallback,
      "en" => en.presence || fallback,
      "ja" => ja.presence || fallback
    }
  end
end
