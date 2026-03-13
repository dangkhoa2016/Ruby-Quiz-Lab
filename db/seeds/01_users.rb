puts "-> Creating Users..."

admin = User.find_or_create_by!(email: "admin@rubyquiz.com") do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.name = "System Admin"
  u.role = :admin
  u.preferred_locale = "vi"
end
puts "   [+] Created Admin: #{admin.email} (Role: #{admin.role})"

editor = User.find_or_create_by!(email: "editor@rubyquiz.com") do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.name = "Content Editor"
  u.role = :content_editor
  u.preferred_locale = "en"
end
puts "   [+] Created Editor: #{editor.email} (Role: #{editor.role})"

student = User.find_or_create_by!(email: "student@rubyquiz.com") do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.name = "Typical Student"
  u.role = :student
  u.preferred_locale = "vi"
end
puts "   [+] Created Student: #{student.email} (Role: #{student.role})"

puts "-> Finished creating Users."
