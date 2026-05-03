# Ruby Quiz Lab

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](README.vi.md)

Ruby Quiz Lab is a quiz/examination platform built with **Ruby on Rails 8.1** using a modern architecture. It supports question bank administration, bulk data import, end-user quiz participation, history tracking, and performance reporting.

The project currently uses a full-stack Rails architecture with **Hotwire + Turbo + Stimulus + TailwindCSS**, clearly separating **Admin** and **User/Student** workflows while also supporting background jobs and containerized deployment. The repository structure indicates that this is a production-oriented application rather than a basic demo. Standard Rails directories (`app`, `config`, `db`, `spec`) along with components such as `.kamal`, `Dockerfile`, `Sidekiq`, `Redis`, `Pundit`, `Devise`, and `Mobility` demonstrate that the system is designed for scalability.

---

## Key Features

### Students / Users

* Sign up / sign in through a dedicated user area (`/user/auth`)
* Create new quizzes by topic / level
* Take quizzes and submit answers
* View detailed results
* Track quiz history
* Monitor personal statistics (accuracy, average score, total quizzes)

### Admin

* Admin dashboard (`/admin`)
* Topic management
* Question management
* Bulk question import (Question Imports)
* Question status updates
* User management
* View reports and export data
* Monitor background jobs through the Sidekiq dashboard

### System

* Authorization with **Pundit**
* Authentication with **Devise**
* Multilingual support via **Mobility** (e.g. `vi`, `en`, `ja`)
* Background processing with **Sidekiq + Redis**
* Queue/cache/cable via **Solid Queue / Solid Cache / Solid Cable**
* Pagination with **Pagy**
* Docker + Kamal deployment

---

## Tech Stack

| Layer               | Technology                                 |
| ------------------- | ------------------------------------------ |
| Backend             | Ruby on Rails 8.1                          |
| Frontend            | Hotwire, Turbo, Stimulus                   |
| Styling             | Tailwind CSS                               |
| Database            | SQLite3 (default)                          |
| Auth                | Devise                                     |
| Authorization       | Pundit                                     |
| Background Jobs     | Sidekiq + Redis                            |
| i18n / Translations | Mobility                                   |
| Testing             | RSpec, FactoryBot, Faker, Shoulda Matchers |
| Deployment          | Docker, Kamal                              |

---

## Database Domain Model (Overview)

Main schema tables:

* `users` — users + admin roles
* `topics` + `topic_translations`
* `questions` + `question_translations`
* `answers` + `answer_translations`
* `quizzes`
* `quiz_questions`
* `user_answers`
* `user_stats`
* `question_imports`
* `activity_logs`

### Data Flow:

1. Admin creates/imports Topics + Questions + Answers
2. User selects a quiz
3. System generates `quiz_questions`
4. User submits → stores `user_answers`
5. System calculates score + updates `user_stats`

---

## Local Environment Setup

### Requirements

* Ruby (according to `.ruby-version`)
* Bundler
* SQLite3
* Redis
* Node is optional under the default Rails Importmap approach

### Setup

```bash
git clone https://github.com/dangkhoa2016/Ruby-Quiz-Lab.git
cd Ruby-Quiz-Lab
bundle install
cp .env.example .env
bin/rails db:create db:migrate
bin/dev
````

### Run Sidekiq

```bash
bundle exec sidekiq
```

---

## Test Suite

```bash
bundle exec rspec
```

### Code Quality

```bash
bundle exec rubocop
bundle exec brakeman
bundle exec bundler-audit
```

---

## Deployment

The project supports:

### Docker

```bash
docker build -t ruby-quiz-lab .
```

### Kamal

```bash
kamal setup
kamal deploy
```

---

## Notable Directory Structure

```txt
app/           # MVC, controllers, views, jobs
config/        # routes, environments, initializers
db/            # schema + migrations
spec/          # RSpec tests
documents/     # documentation/import templates
lib/           # service objects / extensions
public/        # static assets
```

---

## Architectural Strengths

### Advantages

* Modern Rails 8 stack
* Clear admin/user separation
* Strong multilingual support
* Large-scale quiz data import
* Production deployment ready
* Basic observability via activity logs + Sidekiq

### Recommended Future Enhancements

* Add API mode (JSON/GraphQL)
* Leaderboard / ranking system
* Advanced timed quizzes
* Question randomization strategy
* Media attachments for questions
* Full CI/CD workflow

---

## Ideal Use Cases

Ruby Quiz Lab is well-suited for:

* Online learning systems
* Internal assessment platforms
* Certification practice systems
* Language / technical skill quizzes

---

## License

This project is licensed under the [MIT License](./LICENSE).
