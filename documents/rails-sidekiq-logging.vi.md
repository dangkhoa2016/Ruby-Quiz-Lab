# Hướng Dẫn Cấu Hình Log Rails và Sidekiq

[Đọc tài liệu này bằng tiếng Anh](./rails-sidekiq-logging.en.md)

## Tổng quan

Mục tiêu của thay đổi này là giúp bạn chuyển đổi hành vi logging giữa development và production dễ dàng hơn, không cần sửa file Ruby mỗi lần.

Cấu hình hiện tại áp dụng cho cả background workers lẫn các lệnh Rails thông thường như `bin/rails`, `rails runner`, và `rake`.

## Các file liên quan

- `config/application.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/initializers/sidekiq.rb`

## Điểm thay đổi chính

Hệ thống log hiện tại hỗ trợ bật tắt bằng biến môi trường cho:

- Log chính của Rails và Sidekiq
- SQL query log của Active Record
- Verbose query annotations
- Mức độ chi tiết của log

Khi Rails logging đang bật:

- các lệnh Rails thông thường sẽ ghi ra cả STDOUT và `log/<environment>.log`
- Sidekiq sẽ ghi ra cả STDOUT và `log/sidekiq_<environment>.log`

Riêng với Sidekiq:

- Nếu Rails logging đang bật, log Sidekiq sẽ được ghi ra cả STDOUT và file `log/sidekiq_<environment>.log`.
- Nếu Rails logging đang tắt, Sidekiq sẽ dùng null logger và không ghi log ứng dụng thông thường.
- SQL logging cho job vẫn có thể điều khiển riêng, độc lập với logger chính.

## Các biến môi trường

### `RAILS_LOG_ENABLED`

Điều khiển logger chính được dùng bởi Rails và Sidekiq.

Biến này ảnh hưởng tới web requests, `bin/rails`, `rails runner`, `rake`, và log của Sidekiq server.

- `true`: bật Rails và Sidekiq log
- `false`: tắt Rails và Sidekiq log

### `SQL_QUERY_LOG_ENABLED`

Điều khiển việc ghi log SQL query của Active Record.

- `true`: ghi log SQL query
- `false`: không ghi log SQL query

### `RAILS_LOG_LEVEL`

Điều khiển mức log khi logger chính đang bật.

Giá trị phổ biến:

- `debug`
- `info`
- `warn`
- `error`

### `VERBOSE_QUERY_LOGS`

Điều khiển verbose query annotations, ví dụ thông tin gợi ý vị trí source code trong SQL log.

- `true`: bật thông tin query chi tiết
- `false`: tắt thông tin query chi tiết

## Bảng tóm tắt nhanh

| Biến | Ảnh hưởng tới | Mặc định ở development | Mặc định ở production |
| --- | --- | --- | --- |
| `RAILS_LOG_ENABLED` | Rails requests, `bin/rails`, `rails runner`, `rake`, log của Sidekiq server | `true` | `true` |
| `SQL_QUERY_LOG_ENABLED` | SQL log của Active Record trong tiến trình Rails và Sidekiq | `true` | `false` |
| `RAILS_LOG_LEVEL` | Mức độ chi tiết của logger chính cho Rails và Sidekiq | `debug` | `info` |
| `VERBOSE_QUERY_LOGS` | Phần chú thích chi tiết đi kèm SQL log | `true` | `false` |

## Sơ đồ luồng log

```mermaid
flowchart TD
  A[Yêu cầu Rails và các lệnh Rails] --> B{RAILS_LOG_ENABLED}
  S[Sidekiq jobs và server] --> B
  B -- true --> C[Tagged logger]
  C --> D[STDOUT]
  C --> E[file log theo environment]
  S --> F[file sidekiq theo environment]
  G{SQL_QUERY_LOG_ENABLED} --> H[ActiveRecord SQL logger]
  H --> D
  H --> E
  B -- false --> I[Null logger]
```

## Mặc định theo môi trường

### Development

- `RAILS_LOG_ENABLED=true`
- `SQL_QUERY_LOG_ENABLED=true`
- `VERBOSE_QUERY_LOGS=true`
- `RAILS_LOG_LEVEL=debug`

Chế độ này phù hợp để phát triển và debug background jobs.

Với cấu hình mặc định, các lệnh Rails sẽ ghi vào `log/development.log` và Sidekiq sẽ ghi vào `log/sidekiq_development.log`.

### Production

- `RAILS_LOG_ENABLED=true`
- `SQL_QUERY_LOG_ENABLED=false`
- `VERBOSE_QUERY_LOGS=false`
- `RAILS_LOG_LEVEL=info`

Chế độ này giúp log production gọn hơn và giảm nhiều SQL log không cần thiết nếu bạn không chủ động bật lên.

Với cấu hình mặc định, các lệnh Rails sẽ ghi vào `log/production.log` và Sidekiq sẽ ghi vào `log/sidekiq_production.log`.

## Chi tiết hành vi của các lệnh Rails

Logger chính của Rails được cấu hình trong các file environment.

Khi `RAILS_LOG_ENABLED=true`, các lệnh như `bin/rails db:drop db:create db:schema:load`, `rails runner`, và `bundle exec rake topics:import` sẽ ghi log ra cả:

- STDOUT
- `log/<environment>.log`

Khi `RAILS_LOG_ENABLED=false`, logger chính của Rails sẽ chuyển sang null logger, nên log của các lệnh Rails thông thường sẽ không còn được ghi vào file log của môi trường.

## Chi tiết hành vi của Sidekiq

Trong `config/initializers/sidekiq.rb`, logger được tạo theo trình tự sau:

1. Đọc mức log hiện tại của Rails.
2. Kiểm tra có bật Rails logging hay không.
3. Kiểm tra có bật SQL query logging hay không.
4. Nếu Rails logging đang bật:
   - tạo file logger tại `log/sidekiq_<environment>.log`
   - tạo STDOUT logger
   - ghi log ra cả hai nơi
5. Nếu Rails logging đang tắt:
   - dùng null logger
6. Nếu SQL logging đang bật:
   - gán `ActiveRecord::Base.logger`
   - nếu logger chính đang tắt, SQL log vẫn có thể được ghi ra STDOUT bằng một logger riêng

Cơ chế này hữu ích khi bạn muốn tắt log ứng dụng thông thường nhưng vẫn theo dõi truy vấn database của jobs.

## Ví dụ sử dụng

### Tắt toàn bộ log Rails và Sidekiq

```bash
RAILS_LOG_ENABLED=false bundle exec sidekiq
```

### Giữ log Sidekiq nhưng tắt SQL query log

```bash
SQL_QUERY_LOG_ENABLED=false bundle exec sidekiq
```

### Bật SQL query log trong production để debug tạm thời

```bash
RAILS_ENV=production SQL_QUERY_LOG_ENABLED=true bundle exec sidekiq
```

### Tăng mức độ chi tiết của log tạm thời

```bash
RAILS_LOG_LEVEL=debug bundle exec sidekiq
```

### Chạy các lệnh Rails và vẫn ghi log vào file môi trường

```bash
bin/rails db:drop db:create db:schema:load
rails runner db/seeds/01_users.rb
bundle exec rake topics:import
```

## Khuyến nghị sử dụng

- Nên dùng mặc định trong development.
- Trong production, chỉ nên bật SQL logging khi cần debug vấn đề cụ thể.
- Ưu tiên override ngắn hạn qua ENV thay vì sửa code và deploy chỉ để đổi mức log.
- Nếu cần debug SQL của jobs, hãy bật `SQL_QUERY_LOG_ENABLED=true` mà không cần sửa logic ứng dụng.
- Nếu bạn muốn giữ log của các lệnh Rails trong `log/<environment>.log`, hãy để `RAILS_LOG_ENABLED=true`.

## File nguồn liên quan

- [Cấu hình ứng dụng](../config/application.rb)
- [Môi trường development](../config/environments/development.rb)
- [Môi trường production](../config/environments/production.rb)
- [Sidekiq initializer](../config/initializers/sidekiq.rb)
