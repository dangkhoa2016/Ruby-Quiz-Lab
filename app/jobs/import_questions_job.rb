class ImportQuestionsJob < ApplicationJob
  queue_as :default

  def perform(question_import_id)
    progress = QuestionImport.includes(:admin).find_by(id: question_import_id)
    return if progress.blank?
    admin = progress.admin
    return if admin.blank?
    return if stale_job?(progress)

    resolved_locale = resolve_locale(progress.requested_locale, admin)

    Current.locale = resolved_locale

    I18n.with_locale(resolved_locale) do
      progress.mark_processing! unless progress.processing?

      result = ImportQuestionsService.call(progress.temp_file_path, progress.file_format, admin, progress: progress)

      if result.errors.any?
        first_error = result.errors.first
        progress&.mark_failed!(
          error_message: first_error[:messages].first,
          success_count: result.success_count,
          error_count: result.errors.size
        )
      else
        progress&.mark_completed!(
          success_count: result.success_count,
          error_count: result.errors.size
        )
      end

      log_activity(
        admin: admin,
        question_import_id: progress.id,
        format: progress.file_format,
        success_count: result.success_count,
        error_count: result.errors.size,
        errors: result.errors.first(10)
      )
    end
  rescue StandardError => e
    progress&.mark_failed!(error_message: e.message)

    log_activity(
      admin: admin,
      question_import_id: progress&.id,
      format: progress&.file_format,
      success_count: 0,
      error_count: 1,
      errors: [{ row: nil, messages: [e.message] }]
    )
    Rails.logger.warn("[ImportQuestionsJob] Failed: #{e.class}: #{e.message}")
  ensure
    Current.reset
  end

  private

  def stale_job?(progress)
    progress.active_job_id.present? && progress.active_job_id != job_id
  end

  def log_activity(admin:, question_import_id:, format:, success_count:, error_count:, errors:)
    ActivityLog.create!(
      admin: admin,
      event_type: "admin_import_questions",
      metadata: {
        question_import_id: question_import_id,
        format: format,
        success_count: success_count,
        error_count: error_count,
        errors: errors
      }
    )
  end

  def resolve_locale(locale, admin)
    candidate = locale.presence || admin.preferred_locale.presence || I18n.locale
    normalized = candidate.to_s.to_sym
    I18n.available_locales.include?(normalized) ? normalized : I18n.default_locale
  end
end
