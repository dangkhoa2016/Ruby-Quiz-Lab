class ImportQuestionsJob < ApplicationJob
  queue_as :default

  def perform(*args)
    execution = resolve_execution_context(args)
    return if execution.blank?

    progress = execution[:progress]
    admin = execution[:admin]
    resolved_locale = resolve_locale(execution[:locale], admin)

    Current.locale = resolved_locale

    I18n.with_locale(resolved_locale) do
      progress.mark_processing! if progress.present? && !progress.processing?

      result = ImportQuestionsService.call(execution[:file_path], execution[:format], admin, progress: progress)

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
        format: execution[:format],
        success_count: result.success_count,
        error_count: result.errors.size,
        errors: result.errors.first(10)
      )
    end
  rescue StandardError => e
    progress&.mark_failed!(error_message: e.message)

    if admin.present?
      log_activity(
        admin: admin,
        question_import_id: progress&.id,
        format: execution&.dig(:format),
        success_count: 0,
        error_count: 1,
        errors: [{ row: nil, messages: [e.message] }]
      )
    end
    Rails.logger.warn("[ImportQuestionsJob] Failed: #{e.class}: #{e.message}")
  ensure
    Current.reset
  end

  private

  def resolve_execution_context(args)
    case args.length
    when 1
      resolve_current_execution(args.first)
    when 3, 4, 5
      resolve_legacy_execution(*args)
    else
      raise ArgumentError, "wrong number of arguments (given #{args.length}, expected 1, 3, 4, or 5)"
    end
  end

  def resolve_current_execution(question_import_id)
    progress = QuestionImport.includes(:admin).find_by(id: question_import_id)
    return if progress.blank?

    admin = progress.admin
    return if admin.blank?
    return if stale_job?(progress)

    {
      admin: admin,
      progress: progress,
      file_path: progress.temp_file_path,
      format: progress.file_format,
      locale: progress.requested_locale
    }
  end

  def resolve_legacy_execution(file_path, format, admin_id, question_import_id = nil, locale = nil)
    admin = User.find_by(id: admin_id)
    return if admin.blank?

    progress = QuestionImport.includes(:admin).find_by(id: question_import_id, admin_id: admin.id) if question_import_id.present?
    return if progress.present? && stale_job?(progress)

    {
      admin: admin,
      progress: progress,
      file_path: progress&.temp_file_path.presence || file_path,
      format: progress&.file_format.presence || format,
      locale: progress&.requested_locale.presence || locale
    }
  end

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
