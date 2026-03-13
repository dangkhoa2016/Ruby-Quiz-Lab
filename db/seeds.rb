puts "Deleting old data..."
User.destroy_all

puts "Creating Admin..."
User.create!(
  email: 'admin@example.com',
  password: 'password',
  password_confirmation: 'password',
  name: 'Super Admin',
  role: :admin,
  status: :active
)

puts "Creating Content Editor..."
User.create!(
  email: 'editor@example.com',
  password: 'password',
  password_confirmation: 'password',
  name: 'Content Editor',
  role: :content_editor,
  status: :active
)

puts "Creating Student..."
User.create!(
  email: 'student@example.com',
  password: 'password',
  password_confirmation: 'password',
  name: 'John Doe',
  role: :student,
  status: :active,
  preferred_locale: 'vi'
)

puts "Seed completed!"
