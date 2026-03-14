puts "==== STARTING DATABASE SEED ===="

puts "Cleaning up database..."
ActivityLog.destroy_all
UserStat.destroy_all
QuizQuestion.destroy_all
UserAnswer.destroy_all
Quiz.destroy_all
Answer.destroy_all
Question.destroy_all
Topic.destroy_all
User.destroy_all
puts "Cleanup completed!\n\n"

# Load all seed files from db/seeds in alphabetical order
Dir[Rails.root.join('db', 'seeds', '*.rb')].sort.each do |seed_file|
  puts "----------------------------------------"
  puts "Running file: #{File.basename(seed_file)}"
  puts "----------------------------------------"
  
  require seed_file
  
  puts "\n"
end

puts "==== DATABASE SEED COMPLETED SUCCESSFULLY 🌱 ===="
