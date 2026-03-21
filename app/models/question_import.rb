class QuestionImport < ApplicationRecord
  include ActionView::RecordIdentifier
  include ActionView::Helpers::DateHelper

  RECENT_IMPORT_LIMIT = 5
  SAVE_BATCH_SIZE = 50
  QUEUED_PERCENT = 25
  VALIDATING_START_PERCENT = 35
  VALIDATING_END_PERCENT = 75
  SAVING_START_PERCENT = VALIDATING_END_PERCENT
  SAVING_END_PERCENT = 95

  VALIDATING_SPAN_PERCENT = VALIDATING_END_PERCENT - VALIDATING_START_PERCENT
  SAVING_SPAN_PERCENT = SAVING_END_PERCENT - SAVING_START_PERCENT

  enum :status, {
    queued: 0,
    processing: 1,
    completed: 2,
    failed: 3
  }

  enum :stage, {
    queued: 0,
    processing: 1,
    validating: 2,
    saving: 3,
    completed: 4,
    failed: 5
  }, prefix: true

  belongs_to :admin, class_name: "User", optional: true

  validates :file_name, presence: true
  validates :file_format, inclusion: { in: %w[csv json] }

  after_commit :broadcast_progress, on: :update, if: :broadcastable_change?
  after_commit :broadcast_completion_feedback, on: :update, if: :terminal_status_change?
  after_commit :enqueue_next_import, on: :update, if: :terminal_status_change?

  scope :latest_first, -> { order(created_at: :desc, id: :desc) }
  scope :execution_queue, -> { where(status: [:queued, :processing]).order(created_at: :asc, id: :asc) }
  scope :queued_first, -> { where(status: :queued).order(created_at: :asc, id: :asc) }

  def self.latest_for_admin(admin_id)
    return if admin_id.blank?

    where(admin_id: admin_id).latest_first.first
  end

  def self.recent_for_admin(admin_id, limit: RECENT_IMPORT_LIMIT)
    return [] if admin_id.blank?

    where(admin_id: admin_id).latest_first.limit(limit).to_a
  end

  def self.dispatch_next_for_admin(admin_id)
    return if admin_id.blank?

    admin = User.find_by(id: admin_id)
    return if admin.blank?

    dispatched_import = nil

    admin.with_lock do
      next if where(admin_id: admin_id, status: :processing).exists?

      queued_import = where(admin_id: admin_id).queued_first.first
      next if queued_import.blank?
      next if queued_import.active_job_id.present?

      job = ImportQuestionsJob.perform_later(queued_import.id)
      queued_import.update!(active_job_id: job.job_id, provider_job_id: job.provider_job_id)
      dispatched_import = queued_import
    end

    dispatched_import
  end

  def percent_complete
    return 100 if completed? || failed?
    return QUEUED_PERCENT if queued_like?
    return VALIDATING_START_PERCENT if stage_processing?
    return validating_percent if stage_validating?
    return saving_percent if stage_saving?

    0
  end

  def eta_seconds
    return nil unless processing?
    return nil if started_at.blank?

    if stage_validating?
      return nil if total_rows.to_i <= 0
      return nil if processed_rows.to_i <= 0

      remaining_units = total_rows - processed_rows
      completed_units = processed_rows
    elsif stage_saving?
      return nil if save_total_batches.to_i <= 0
      return nil if save_processed_batches.to_i <= 0

      remaining_units = save_total_batches - save_processed_batches
      completed_units = save_processed_batches
    else
      return nil
    end

    return nil if remaining_units <= 0

    elapsed = Time.current - started_at
    return nil if elapsed <= 0

    ((elapsed / completed_units) * remaining_units).to_i
  end

  def mark_processing!
    update!(
      status: :processing,
      started_at: started_at || Time.current,
      finished_at: nil,
      last_error: nil
    )
  end

  def mark_validating!(total_rows:)
    update!(
      status: :processing,
      stage: :validating,
      total_rows: total_rows,
      processed_rows: 0,
      success_count: 0,
      error_count: 0,
      last_error: nil,
      save_batch_size: SAVE_BATCH_SIZE,
      save_total_batches: 0,
      save_processed_batches: 0
    )
  end

  def mark_saving!(total_batches:, batch_size: SAVE_BATCH_SIZE, success_count: nil, error_count: nil)
    update!(
      status: :processing,
      stage: :saving,
      processed_rows: total_rows,
      save_batch_size: batch_size,
      save_total_batches: total_batches,
      save_processed_batches: 0,
      success_count: success_count.nil? ? self.success_count : success_count,
      error_count: error_count.nil? ? self.error_count : error_count,
      last_error: nil
    )
  end

  def update_validation_progress!(processed_rows:, success_count:, error_count:, last_error: nil)
    update!(
      status: :processing,
      stage: :validating,
      processed_rows: processed_rows,
      success_count: success_count,
      error_count: error_count,
      last_error: last_error.presence || self.last_error
    )
  end

  def update_saving_progress!(save_processed_batches:, success_count: nil, error_count: nil)
    update!(
      status: :processing,
      stage: :saving,
      save_processed_batches: save_processed_batches,
      success_count: success_count.nil? ? self.success_count : success_count,
      error_count: error_count.nil? ? self.error_count : error_count
    )
  end

  def mark_completed!(success_count:, error_count:)
    update!(
      status: :completed,
      stage: :completed,
      processed_rows: total_rows || processed_rows,
      success_count: success_count,
      error_count: error_count,
      save_processed_batches: save_total_batches,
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

  public

  def stage_label
    with_admin_locale do
      I18n.t("admin.question.import_progress.stages.#{stage_key}")
    end
  end

  def stage_description
    with_admin_locale do
      I18n.t(
        "admin.question.import_progress.stage_descriptions.#{stage_key}",
        processed: processed_rows,
        total: total_rows,
        count: success_count,
        current_batch: save_processed_batches,
        total_batches: save_total_batches,
        batch_size: save_batch_size
      )
    end
  end

  def validating_progress_percent
    return 0 if total_rows.to_i <= 0

    ((processed_rows.to_f / total_rows) * 100).round.clamp(0, 100)
  end

  def saving_progress_percent
    return 0 if save_total_batches.to_i <= 0

    ((save_processed_batches.to_f / save_total_batches) * 100).round.clamp(0, 100)
  end

  def total_stage_count
    3
  end

  def completed_stage_count
    return 3 if completed?
    return 0 if queued_like?
    return 1 if validating_like?
    return 2 if stage_saving?

    0
  end

  def current_stage_position
    return 1 if queued_like?
    return 2 if validating_like?
    return 3 if stage_saving? || completed? || failed?

    1
  end

  def stage_timeline
    %w[uploading validating saving]
  end

  def stage_timeline_state(stage_name)
    return :completed if queued_like? && stage_name == "uploading"
    return :pending if queued_like?
    return :completed if completed?

    current_index = stage_timeline.index(timeline_stage_key) || 0
    index = stage_timeline.index(stage_name) || 0
    return :active if index == current_index && (processing? || failed?)
    return :completed if index < current_index

    :pending
  end

  def stage_metric_value
    return nil unless processing?
    return validation_progress_text if stage_validating?
    return saving_progress_text if stage_saving?

    nil
  end

  def validation_progress_text
    "#{processed_rows}/#{total_rows}"
  end

  def saving_progress_text
    "#{save_processed_batches}/#{save_total_batches}"
  end

  def save_batch_summary
    return nil if save_total_batches.to_i <= 0

    with_admin_locale do
      I18n.t(
        "admin.question.import_progress.batch_summary",
        size: save_batch_size,
        current: save_processed_batches,
        total: save_total_batches
      )
    end
  end

  def success_metric_label
    with_admin_locale do
      key = completed? ? "imported" : "valid"
      I18n.t("admin.question.import_progress.metrics.#{key}")
    end
  end

  def queue_position
    return nil unless queued?
    return nil if admin_id.blank? || created_at.blank?

    self.class.execution_queue
              .where(admin_id: admin_id)
              .where("created_at < ? OR (created_at = ? AND id <= ?)", created_at, created_at, id)
              .count
  end

  def imports_ahead_count
    position = queue_position
    return nil if position.nil?

    [position - 1, 0].max
  end

  def queue_badge_label
    return nil unless queued?

    with_admin_locale do
      if imports_ahead_count.to_i.zero?
        I18n.t("admin.question.import_progress.queue_badges.next")
      else
        I18n.t("admin.question.import_progress.queue_badges.position", position: queue_position)
      end
    end
  end

  def queue_detail_label
    return nil unless queued?

    with_admin_locale do
      if imports_ahead_count.to_i.zero?
        I18n.t("admin.question.import_progress.queue_badges.ready")
      else
        I18n.t("admin.question.import_progress.queue_badges.waiting", count: imports_ahead_count)
      end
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

  def stage_key
    return "failed" if failed?
    return "completed" if completed?
    return "queued" if queued_like?
    return "validating" if validating_like?

    stage.presence || "queued"
  end

  def timeline_stage_key
    return inferred_failed_timeline_stage if failed?
    return "saving" if completed?
    return "validating" if stage_validating?
    return "validating" if stage_processing?
    return "saving" if stage_saving?

    "uploading"
  end

  def queued_like?
    queued? || (stage_processing? && total_rows.to_i <= 0)
  end

  def validating_like?
    stage_validating? || (stage_processing? && total_rows.to_i.positive?)
  end

  def validating_percent
    VALIDATING_START_PERCENT + ((validating_progress_percent / 100.0) * VALIDATING_SPAN_PERCENT).round
  end

  def saving_percent
    SAVING_START_PERCENT + ((saving_progress_percent / 100.0) * SAVING_SPAN_PERCENT).round
  end

  def inferred_failed_timeline_stage
    return "saving" if save_total_batches.to_i.positive?
    return "validating" if total_rows.to_i.positive?

    "uploading"
  end

  def terminal_status_change?
    saved_change_to_status? && (completed? || failed?)
  end

  def broadcastable_change?
    saved_change_to_status? ||
      saved_change_to_stage? ||
      saved_change_to_processed_rows? ||
      saved_change_to_total_rows? ||
      saved_change_to_save_batch_size? ||
      saved_change_to_save_total_batches? ||
      saved_change_to_save_processed_batches? ||
      saved_change_to_success_count? ||
      saved_change_to_error_count? ||
      saved_change_to_last_error? ||
      saved_change_to_finished_at?
  end

  def broadcast_progress
    return if admin_id.blank?

    latest_import = self.class.latest_for_admin(admin_id) || self
    recent_imports = self.class.recent_for_admin(admin_id)

    safely_broadcast do
      Turbo::StreamsChannel.broadcast_replace_to(
        [admin, :question_imports],
        target: "latest-question-import-status",
        partial: "admin/questions/latest_import_status",
        locals: {
          latest_question_import: latest_import,
          recent_question_imports: recent_imports
        }
      )

      QuestionImportsChannel.broadcast_to(
        admin,
        {
          latest_import_status_html: rendered_latest_import_status(latest_import, recent_imports),
          import_id: latest_import.id,
          status: latest_import.status,
          stage: latest_import.stage
        }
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

  def enqueue_next_import
    self.class.dispatch_next_for_admin(admin_id)
  rescue StandardError => error
    raise unless QueueHealth.unavailable_error?(error)

    Rails.logger.warn("[QuestionImport] Next import dispatch skipped: #{error.class}: #{error.message}")
  end

  def safely_broadcast
    yield
  rescue StandardError => error
    raise unless QueueHealth.unavailable_error?(error)

    Rails.logger.warn("[QuestionImport] Broadcast skipped: #{error.class}: #{error.message}")
  end

  def rendered_latest_import_status(question_import = self, recent_imports = nil)
    with_admin_locale do
      ApplicationController.render(
        partial: "admin/questions/latest_import_status",
        locals: {
          latest_question_import: question_import,
          recent_question_imports: recent_imports || self.class.recent_for_admin(admin_id)
        }
      )
    end
  end
end
