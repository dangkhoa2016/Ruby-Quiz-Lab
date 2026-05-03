# Ruby Quiz Lab

> 🌐 Language / Ngôn ngữ: [English](README.md) | **Tiếng Việt**

Ruby Quiz Lab là một nền tảng quiz/thi trắc nghiệm xây dựng bằng **Ruby on Rails 8.1** với kiến trúc hiện đại, hỗ trợ quản trị ngân hàng câu hỏi, import dữ liệu hàng loạt, làm bài cho người dùng cuối, theo dõi lịch sử và báo cáo hiệu suất.

Dự án hiện sử dụng Rails full-stack với **Hotwire + Turbo + Stimulus + TailwindCSS**, phân tách rõ **Admin** và **User/Student** workflows, đồng thời hỗ trợ background jobs và triển khai containerized. Cấu trúc repository cho thấy đây là một ứng dụng production-oriented hơn là demo cơ bản. Thư mục chuẩn Rails (`app`, `config`, `db`, `spec`) cùng các thành phần như `.kamal`, `Dockerfile`, `Sidekiq`, `Redis`, `Pundit`, `Devise`, `Mobility` cho thấy hệ thống được thiết kế để mở rộng.
---

## Tính năng chính

### Người dùng (Students / Users)

* Đăng ký / đăng nhập khu vực người dùng riêng (`/user/auth`)
* Tạo quiz mới theo chủ đề / level
* Làm bài và nộp bài
* Xem kết quả chi tiết
* Theo dõi lịch sử làm bài
* Theo dõi thống kê cá nhân (accuracy, average score, total quizzes)

### Quản trị viên (Admin)

* Dashboard quản trị (`/admin`)
* Quản lý chủ đề (Topics)
* Quản lý câu hỏi (Questions)
* Import câu hỏi hàng loạt (Question Imports)
* Cập nhật trạng thái câu hỏi
* Quản lý người dùng
* Xem báo cáo và export dữ liệu
* Theo dõi background jobs qua Sidekiq dashboard

### Hệ thống

* Phân quyền bằng **Pundit**
* Xác thực bằng **Devise**
* Đa ngôn ngữ với **Mobility** (ví dụ: `vi`, `en`, `ja`)
* Background processing với **Sidekiq + Redis**
* Queue/cache/cable với **Solid Queue / Solid Cache / Solid Cable**
* Pagination với **Pagy**
* Docker + Kamal deployment

---

## Tech Stack

| Layer               | Công nghệ                                  |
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

## Database Domain Model (Tổng quan)

Các bảng chính trong schema:

* `users` — người dùng + admin roles
* `topics` + `topic_translations`
* `questions` + `question_translations`
* `answers` + `answer_translations`
* `quizzes`
* `quiz_questions`
* `user_answers`
* `user_stats`
* `question_imports`
* `activity_logs`

### Luồng dữ liệu:

1. Admin tạo/import Topic + Question + Answer
2. User chọn quiz
3. Hệ thống sinh `quiz_questions`
4. User submit → lưu `user_answers`
5. Hệ thống tính score + cập nhật `user_stats`

---

## Cài đặt môi trường local

### Yêu cầu

* Ruby (theo `.ruby-version`)
* Bundler
* SQLite3
* Redis
* Node không bắt buộc theo hướng Rails Importmap mặc định

### Setup

```bash
git clone https://github.com/dangkhoa2016/Ruby-Quiz-Lab.git
cd Ruby-Quiz-Lab
bundle install
cp .env.example .env
bin/rails db:create db:migrate
bin/dev
```

### Chạy Sidekiq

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

Dự án hỗ trợ:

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

## Cấu trúc thư mục nổi bật

```txt
app/           # MVC, controllers, views, jobs
config/        # routes, environments, initializers
db/            # schema + migrations
spec/          # RSpec tests
documents/     # tài liệu/import templates
lib/           # service objects / extensions
public/        # static assets
```

---

## Điểm mạnh kiến trúc

### Ưu điểm

* Rails 8 stack hiện đại
* Tách biệt admin/user rõ ràng
* Hỗ trợ đa ngôn ngữ tốt
* Import dữ liệu quiz quy mô lớn
* Production deployment ready
* Có observability cơ bản qua activity logs + Sidekiq

### Hướng mở rộng đề xuất

* Thêm API mode (JSON/GraphQL)
* Leaderboard / ranking system
* Timed quizzes nâng cao
* Question randomization strategy
* Media attachments cho câu hỏi
* CI/CD workflow đầy đủ

---

## Mục tiêu phù hợp

Ruby Quiz Lab phù hợp cho:

* Hệ thống học tập trực tuyến
* Internal assessment platform
* Certification practice system
* Language / technical skill quizzes

---

## Giấy phép

Dự án này được cấp phép theo [MIT License](./LICENSE).
