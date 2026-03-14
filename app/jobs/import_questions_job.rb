class ImportQuestionsJob < ApplicationJob
  queue_as :default

  def perform(file_path, format, admin_id)
    admin  = User.find(admin_id)
    result = ImportQuestionsService.call(file_path, format, admin)

    ActivityLog.create!(
      admin:      admin,
      event_type: "admin_import_questions",
      metadata:   {
        format:        format,
        success_count: result.success_count,
        error_count:   result.errors.size,
        errors:        result.errors.first(10)
      }
    )
  end
end
