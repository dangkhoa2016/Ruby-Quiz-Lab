class QuestionImport < ApplicationRecord
  include ActionView::RecordIdentifier
  include ActionView::Helpers::DateHelper

  enum :status, {
    queued: 0,
    processing: 1,
    completed: 2,
    failed: 3
  }

  belongs_to :admin, class_name: "User", optional: true

  validates :file_name, presence: true
  validates :file_format, inclusion: { in: %w[csv json] }

  after_commit :broadcast_progress, on: :update, if: :broadcastable_change?
  after_commit :broadcast_completion_feedback, on: :update, if: :terminal_status_change?

  def percent_complete
    return 100 if completed? || failed?
    return 0 if queued?
    return 5 if preparing?
    return 95 if persisting?
    return 0 if total_rows.to_i <= 0

    percentage = (processed_rows.to_f / total_rows) * 90
    [[percentage.round, 0].max, 90].min
  end

  def eta_seconds
    return nil if total_rows.to_i <= 0
    return nil if processed_rows.to_i <= 0
    return nil unless processing?
    return nil unless validating?
    return nil if started_at.blank?

    remaining_rows = total_rows - processed_rows
    return nil if remaining_rows <= 0

    elapsed = Time.current - started_at
    return nil if elapsed <= 0

    ((elapsed / processed_rows) * remaining_rows).to_i
  end

  def mark_processing!
    update!(
      status: :processing,
      started_at: started_at || Time.current,
      finished_at: nil,
      last_error: nil
    )
  end

  def mark_completed!(success_count:, error_count:)
    update!(
      status: :completed,
      processed_rows: total_rows || processed_rows,
      success_count: success_count,
      error_count: error_count,
      finished_at: Time.current,
      last_error: nil
    )
  end

  def mark_failed!(error_message:, success_count: nil, error_count: nil)
    update!(
      status: :failed,
      success_count: success_count.nil? ? self.success_count : success_count,
      error_count: error_count.nil? ? self.error_count : error_count,
      finished_at: Time.current,
      last_error: error_message.to_s.truncate(300)
    )
  end

  private

  def preparing?
    processing? && total_rows.to_i <= 0
  end

  def validating?
    processing? && total_rows.to_i.positive? && processed_rows.to_i < total_rows.to_i
  end

  def persisting?
    processing? && total_rows.to_i.positive? && processed_rows.to_i >= total_rows.to_i
  end

  def current_stage_key
    return "queued" if queued?
    return "failed" if failed?
    return "completed" if completed?
    return "preparing" if preparing?
    return "persisting" if persisting?

    "validating"
  end

  public

  def stage_label
    with_admin_locale do
      I18n.t("admin.question.import_progress.stages.#{current_stage_key}")
    end
  end

  def stage_description
    with_admin_locale do
      I18n.t(
        "admin.question.import_progress.stage_descriptions.#{current_stage_key}",
        processed: processed_rows,
        total: total_rows,
        count: success_count
      )
    end
  end

  def success_metric_label
    with_admin_locale do
      key = completed? ? "imported" : "validated"
      I18n.t("admin.question.import_progress.metrics.#{key}")
    end
  end

  def feedback_title
    return nil unless completed? || failed?

    key = completed? ? "success_title" : "error_title"
    with_admin_locale do
      I18n.t("admin.question.import_progress.flash.#{key}")
    end
  end

  def feedback_message
    return completion_message if completed?
    return failure_message if failed?

    nil
  end

  def feedback_tone
    return "success" if completed?
    return "error" if failed?

    nil
  end

  private

  def terminal_status_change?
    saved_change_to_status? && (completed? || failed?)
  end

  def broadcastable_change?
    saved_change_to_status? ||
      saved_change_to_processed_rows? ||
      saved_change_to_total_rows? ||
      saved_change_to_success_count? ||
      saved_change_to_error_count? ||
      saved_change_to_last_error? ||
      saved_change_to_finished_at?
  end

  def broadcast_progress
    return if admin_id.blank?

    safely_broadcast do
      Turbo::StreamsChannel.broadcast_replace_to(
        [admin, :question_imports],
        target: "latest-question-import-status",
        partial: "admin/questions/latest_import_status",
        locals: { latest_question_import: self }
      )
    end
  end

  def broadcast_completion_feedback
    return if admin_id.blank?

    notice_message = completed? ? completion_message : nil
    alert_message = failed? ? failure_message : nil

    safely_broadcast do
      Turbo::StreamsChannel.broadcast_prepend_to(
        [admin, :question_imports],
        target: "live-toast-region",
        partial: "shared/toast_item",
        locals: {
          delay: 12000,
          toast: {
            type: completed? ? "success" : "error",
            title: feedback_title,
            message: completed? ? notice_message : alert_message
          }
        }
      )
    end
  end

  def completion_message
    with_admin_locale do
      I18n.t(
        "admin.question.import_progress.flash.success_message",
        count: success_count,
        errors: error_count,
        file_name: file_name
      )
    end
  end

  def failure_message
    with_admin_locale do
      I18n.t(
        "admin.question.import_progress.flash.error_message",
        file_name: file_name,
        errors: error_count,
        reason: last_error.presence || I18n.t("admin.question.import_progress.flash.unknown_error")
      )
    end
  end

  def with_admin_locale(&block)
    locale = Current.locale.presence || admin&.preferred_locale.presence || I18n.locale
    I18n.with_locale(locale, &block)
  end

  def safely_broadcast
    yield
  rescue StandardError => error
    raise unless QueueHealth.unavailable_error?(error)

    Rails.logger.warn("[QuestionImport] Broadcast skipped: #{error.class}: #{error.message}")
  end
end
