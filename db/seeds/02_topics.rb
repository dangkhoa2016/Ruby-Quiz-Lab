puts "-> Creating Topics..."

topic_ruby = Topic.new(slug: "ruby-core", status: 1)
Mobility.with_locale(:vi) { topic_ruby.name = "Cốt lõi Ruby" }
Mobility.with_locale(:en) { topic_ruby.name = "Ruby Core" }
Mobility.with_locale(:ja) { topic_ruby.name = "Ruby コア" }
topic_ruby.save!
puts "   [+] Created Topic: #{topic_ruby.name(locale: :en)} (Slug: #{topic_ruby.slug})"

topic_rails = Topic.new(slug: "rails-basic", status: 1)
Mobility.with_locale(:vi) { topic_rails.name = "Cơ bản Rails" }
Mobility.with_locale(:en) { topic_rails.name = "Rails Basics" }
Mobility.with_locale(:ja) { topic_rails.name = "Rails の基本" }
topic_rails.save!
puts "   [+] Created Topic: #{topic_rails.name(locale: :en)} (Slug: #{topic_rails.slug})"

puts "-> Finished creating Topics."
