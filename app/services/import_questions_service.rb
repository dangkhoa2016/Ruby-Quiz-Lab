require "set"

class ImportQuestionsService
  PROGRESS_BATCH_SIZE = 5
  SAVE_BATCH_SIZE = QuestionImport::SAVE_BATCH_SIZE

  Result = Struct.new(:success_count, :errors, keyword_init: true)

  def self.call(file_path, format, admin, progress: nil, cleanup_file: true)
    new(file_path, format, admin, progress: progress, cleanup_file: cleanup_file).call
  end

  def initialize(file_path, format, admin, progress: nil, cleanup_file: true)
    @file_path     = file_path
    @format        = format
    @admin         = admin
    @progress      = progress
    @cleanup_file  = cleanup_file
  end

  def call
    rows = parse_file
    staged_questions = []
    errors = []
    seen_fingerprints = Set.new
    existing_fingerprints = existing_question_fingerprints(rows)

    @progress&.mark_validating!(total_rows: rows.size)

    rows.each_with_index do |row, idx|
      row_number = row_number_for(idx)
      processed_rows = idx + 1

      begin
        question = build_question(row)
        if question.valid?
          fingerprint = question_fingerprint(question)
          duplicate_error = duplicate_error_message_for(
            fingerprint,
            seen_fingerprints: seen_fingerprints,
            existing_fingerprints: existing_fingerprints
          )

          if duplicate_error
            errors << { row: row_number, messages: [duplicate_error] }
          else
            seen_fingerprints << fingerprint
            staged_questions << question
          end
        else
          errors << { row: row_number, messages: question.errors.full_messages }
        end
      rescue StandardError => e
        errors << { row: row_number, messages: [e.message] }
      end

      persist_progress(
        processed_rows: processed_rows,
        success_count: staged_questions.size,
        error_count: errors.size,
        force: (processed_rows % PROGRESS_BATCH_SIZE).zero? || processed_rows == rows.size
      )
    end

    if errors.empty?
      persist_in_batches(staged_questions, errors)
    else
      staged_questions.clear
    end

    final_success_count = errors.any? ? 0 : staged_questions.size

    @progress&.update!(
      stage: errors.any? ? :validating : :saving,
      processed_rows: rows.size,
      success_count: final_success_count,
      error_count: errors.size,
      last_error: errors.first&.dig(:messages)&.first
    )

    Result.new(success_count: final_success_count, errors: errors)
  ensure
    File.delete(@file_path) if @cleanup_file && File.exist?(@file_path)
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
        "title"      => localized_csv_value(row, "title"),
        "description" => localized_csv_value(row, "description"),
        "text"       => { "vi" => row["text_vi"], "en" => row["text_en"], "ja" => row["text_ja"] },
        "explanation" => localized_csv_value(row, "explanation"),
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
    payload = JSON.parse(File.read(@file_path))
    unless payload.is_a?(Array)
      raise ArgumentError, I18n.t("admin.question.messages.import_json_root_array")
    end

    payload
  rescue JSON::ParserError
    raise ArgumentError, I18n.t("admin.question.messages.import_json_invalid")
  end

  def build_question(row)
    unless row.is_a?(Hash)
      raise ArgumentError, I18n.t("admin.question.messages.import_json_question_object")
    end

    topic = Topic.find_by(slug: row["topic_slug"])
    if topic.nil?
      slug = row["topic_slug"].presence || "(blank)"
      raise ArgumentError, I18n.t("admin.question.messages.import_topic_not_found", slug: slug)
    end

    question_title = normalized_text(row["title"] || row[:title])
    question_description = normalized_text(row["description"] || row[:description])
    question_text = normalized_text(row["text"])
    question_explanation = normalized_text(row["explanation"] || row[:explanation])
    answers = row["answers"] || row[:answers]
    unless answers.is_a?(Array)
      raise ArgumentError, I18n.t("admin.question.messages.import_json_answers_array")
    end

    answers_attributes = answers.map do |ans|
      unless ans.is_a?(Hash)
        raise ArgumentError, I18n.t("admin.question.messages.import_json_answer_object")
      end

      answer_text = normalized_text(ans["text"] || ans[:text])
      is_correct = if ans.key?("correct")
        ans["correct"]
      else
        ans[:correct]
      end

      {
        text_vi:    answer_text["vi"],
        text_en:    answer_text["en"],
        text_ja:    answer_text["ja"],
        is_correct: is_correct
      }
    end

    Question.new(
      topic:              topic,
      level:              row["level"],
      title_vi:           question_title["vi"],
      title_en:           question_title["en"],
      title_ja:           question_title["ja"],
      description_vi:     question_description["vi"],
      description_en:     question_description["en"],
      description_ja:     question_description["ja"],
      text_vi:            question_text["vi"],
      text_en:            question_text["en"],
      text_ja:            question_text["ja"],
      explanation_vi:     question_explanation["vi"],
      explanation_en:     question_explanation["en"],
      explanation_ja:     question_explanation["ja"],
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
    unless text_hash.is_a?(Hash)
      raise ArgumentError, I18n.t("admin.question.messages.import_text_structure_invalid")
    end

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

  def localized_csv_value(row, prefix)
    {
      "vi" => row["#{prefix}_vi"],
      "en" => row["#{prefix}_en"],
      "ja" => row["#{prefix}_ja"]
    }
  end

  def persist_progress(processed_rows:, success_count:, error_count:, force: false)
    return if @progress.blank?
    return unless force

    @progress.update_validation_progress!(
      processed_rows: processed_rows,
      success_count: success_count,
      error_count: error_count
    )
  end

  def persist_in_batches(staged_questions, errors)
    return if staged_questions.empty?

    total_batches = (staged_questions.size.to_f / SAVE_BATCH_SIZE).ceil
    @progress&.mark_saving!(
      total_batches: total_batches,
      batch_size: SAVE_BATCH_SIZE,
      success_count: staged_questions.size,
      error_count: errors.size
    )

    staged_questions.each_slice(SAVE_BATCH_SIZE).with_index(1) do |batch, batch_index|
      ActiveRecord::Base.transaction do
        batch.each(&:save!)
      end

      @progress&.update_saving_progress!(
        save_processed_batches: batch_index,
        error_count: errors.size
      )
    end
  end

  def existing_question_fingerprints(rows)
    topic_slugs = rows.filter_map do |row|
      next unless row.is_a?(Hash)

      row["topic_slug"] || row[:topic_slug]
    end.uniq

    topic_ids = Topic.where(slug: topic_slugs).pluck(:id)
    return Set.new if topic_ids.empty?

    Question
      .includes(:translations, answers: :translations)
      .where(topic_id: topic_ids)
      .each_with_object(Set.new) do |question, fingerprints|
        fingerprints << question_fingerprint(question)
      end
  end

  def duplicate_error_message_for(fingerprint, seen_fingerprints:, existing_fingerprints:)
    return I18n.t("admin.question.messages.import_duplicate_existing") if existing_fingerprints.include?(fingerprint)
    return I18n.t("admin.question.messages.import_duplicate_in_file") if seen_fingerprints.include?(fingerprint)

    nil
  end

  def question_fingerprint(question)
    {
      topic_id: question.topic_id || question.topic&.id,
      level: question.level.to_s,
      title: localized_attribute_signature(question, :title),
      description: localized_attribute_signature(question, :description),
      text: localized_attribute_signature(question, :text),
      explanation: localized_attribute_signature(question, :explanation),
      answers: answer_signatures(question)
    }
  end

  def localized_attribute_signature(record, attribute)
    available_locales.map do |locale|
      normalize_signature_value(record.public_send("#{attribute}_#{locale}"))
    end
  end

  def answer_signatures(question)
    question.answers.reject(&:marked_for_destruction?).map do |answer|
      [
        localized_attribute_signature(answer, :text),
        ActiveModel::Type::Boolean.new.cast(answer.is_correct)
      ]
    end.sort
  end

  def normalize_signature_value(value)
    value.to_s.strip
  end

  def available_locales
    @available_locales ||= I18n.available_locales.map(&:to_s)
  end
end
