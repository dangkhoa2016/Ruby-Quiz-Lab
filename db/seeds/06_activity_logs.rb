puts "Seeding Activity Logs..."

ActivityLog.destroy_all

students = User.where(role: :student)
admin = User.find_by(role: :admin)

students.each do |student|
  ActivityLog.create!(
    user: student,
    event_type: "user_login",
    metadata: { "browser" => "Chrome", "os" => "Windows 11" },
    ip_address: "192.168.1.#{rand(2..254)}",
    created_at: Time.current - rand(5..10).days
  )
  
  if student.quizzes.any?
    ActivityLog.create!(
      user: student,
      event_type: "quiz_completed",
      metadata: { "quiz_id" => student.quizzes.first.id, "score" => student.quizzes.first.score },
      ip_address: "192.168.1.#{rand(2..254)}",
      created_at: Time.current - rand(1..4).days
    )
  end
end

if admin
  ActivityLog.create!(
    admin: admin,
    event_type: "topic_published",
    metadata: { "topic_id" => 1, "topic_slug" => "ruby-basics" },
    ip_address: "10.0.0.1",
    created_at: Time.current - 15.days
  )
end

puts "Created #{ActivityLog.count} Activity Logs."
