// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import { createConsumer } from "@rails/actioncable"
import "@hotwired/turbo-rails"
import "controllers"

window.App ||= {}
window.App.cable ||= createConsumer()
