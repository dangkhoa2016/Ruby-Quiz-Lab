# Hướng Dẫn Biến Môi Trường Cho RubyQuizLab

[Đọc tài liệu này bằng tiếng Anh](./environment-variables.en.md)

## Tổng quan

Tài liệu này tổng hợp các biến môi trường hiện đang được dùng trong mã nguồn RubyQuizLab và giải thích cách chuẩn bị giá trị cho development, staging, và production.

Hiện tại ứng dụng chỉ định nghĩa các môi trường Rails sau:

- `development`
- `test`
- `production`

Hiện chưa có file môi trường Rails riêng cho `staging`. Vì vậy khi deploy staging, nên dùng `RAILS_ENV=production` và tách giá trị riêng của staging vào một file env khác.

## Các file đã được kiểm tra

Danh sách biến môi trường trong tài liệu này được rút ra từ mã hiện tại trong:

- `config/application.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/environments/test.rb`
- `app/helpers/application_helper.rb`
- `config/puma.rb`
- `config/cable.yml`
- `config/queue.yml`
- `config/initializers/sidekiq.rb`
- `config/initializers/cache_store.rb`
- `config/deploy.yml`
- `.kamal/secrets`
- `lib/tasks/import_topics.rake`

## Các file env mẫu trong repository

Repository hiện có các file mẫu sau:

- `.env.example`: file tham chiếu tổng hợp toàn bộ biến
- `.env.development.example`: giá trị khuyến nghị cho local development
- `.env.staging.example`: giá trị khuyến nghị cho staging
- `.env.production.example`: giá trị khuyến nghị cho production

## Các biến môi trường tìm thấy trong mã nguồn

### Nhóm runtime

#### `RAILS_ENV`

Điều khiển môi trường Rails đang chạy.

- Development: `development`
- Staging: `production`
- Production: `production`

#### `RAILS_MASTER_KEY`

Cần cho việc boot production-like và deploy bằng Kamal.

Đây là secret quan trọng nhất trong luồng deploy hiện tại.

#### `PORT`

Puma dùng biến này để chọn cổng lắng nghe.

Giá trị mặc định trong file mẫu: `3000`

#### `RAILS_MAX_THREADS`

Được dùng cho Puma và pool kết nối SQLite.

Giá trị mặc định trong file mẫu: `5`

#### `RAILS_LOG_LEVEL`

Điều khiển mức độ chi tiết của log Rails.

Giá trị khuyến nghị:

- Development: `debug`
- Staging: `info`
- Production: `info`

#### `RAILS_LOG_ENABLED`

Điều khiển việc bật logger chính của Rails.

Giá trị khuyến nghị:

- Development: `true`
- Staging: `true`
- Production: `true`

#### `SQL_QUERY_LOG_ENABLED`

Điều khiển việc ghi SQL log của Active Record.

Giá trị khuyến nghị:

- Development: `true`
- Staging: `false`
- Production: `false`

#### `VERBOSE_QUERY_LOGS`

Điều khiển phần chú thích chi tiết cho SQL query.

Giá trị khuyến nghị:

- Development: `true`
- Staging: `false`
- Production: `false`

#### `RAILS_TURBO_PREFETCH`

Điều khiển tính năng Turbo link prefetch của Rails.

Mặc định ứng dụng đang coi biến này là `true` nếu không được thiết lập.

Thiết lập `RAILS_TURBO_PREFETCH=false` để tắt prefetch toàn app.

Giá trị khuyến nghị:

- Development: `true`
- Staging: `true`
- Production: `true`

#### `REDIS_URL`

Được dùng bởi:

- Sidekiq
- Redis cache store initializer
- Action Cable fallback trong development

Ví dụ giá trị local:

```bash
REDIS_URL=redis://127.0.0.1:6379/0
```

#### `ACTION_CABLE_REDIS_URL`

Biến override riêng cho Action Cable Redis trong development.

Nếu không có, code sẽ fallback về `REDIS_URL`.

#### `JOB_CONCURRENCY`

Được dùng trong `config/queue.yml` để đặt số process worker.

Giá trị mẫu mặc định: `1`

#### `SOLID_QUEUE_IN_PUMA`

Điều khiển việc chạy Solid Queue supervisor bên trong Puma.

Giá trị khuyến nghị:

- Development: `false`
- Staging: `true` nếu deploy một server
- Production: `true` nếu deploy một server

Đặt `false` nếu jobs chạy ở process hoặc máy riêng.

### Nhóm CI và tác vụ phụ

#### `CI`

Được môi trường test dùng để quyết định có bật eager loading hay không.

#### `FILE`

Được dùng bởi rake task import topics.

Ví dụ:

```bash
FILE=tmp/docs/topics_rails_notes.json
```

#### `DRY_RUN`

Được dùng bởi rake task import topics để chạy thử mà không lưu thay đổi.

Ví dụ:

```bash
DRY_RUN=true
```

### Nhóm deploy tooling và hook tuỳ chọn

#### `KAMAL_REGISTRY_PASSWORD`

Chỉ cần nếu container registry yêu cầu xác thực.

#### `GITHUB_TOKEN`

Không bắt buộc. Chỉ cần nếu quá trình build image hoặc hook của Kamal cần truy cập GitHub.

#### `KAMAL_DESTINATION`

Không bắt buộc. Hữu ích khi dùng custom Kamal hooks hoặc luồng deploy có nhiều destination.

## Bộ ENV tối thiểu theo từng môi trường

### Development

Bộ tối thiểu thực dụng:

```bash
RAILS_ENV=development
REDIS_URL=redis://127.0.0.1:6379/0
ACTION_CABLE_REDIS_URL=redis://127.0.0.1:6379/0
```

Lưu ý:

- SQLite đã được cấu hình sẵn cho local, nên không cần ENV cho database.
- `RAILS_MASTER_KEY` thường không cần cho luồng development thông thường.

### Staging

Bộ tối thiểu hiện tại để deploy và boot:

```bash
RAILS_ENV=production
RAILS_MASTER_KEY=replace-with-staging-master-key
```

Chỉ cần thêm nếu có điều kiện:

- `KAMAL_REGISTRY_PASSWORD`
- `GITHUB_TOKEN`

Khuyến nghị vận hành:

```bash
RAILS_LOG_LEVEL=info
RAILS_LOG_ENABLED=true
SQL_QUERY_LOG_ENABLED=false
VERBOSE_QUERY_LOGS=false
RAILS_TURBO_PREFETCH=true
SOLID_QUEUE_IN_PUMA=true
```

### Production

Bộ tối thiểu hiện tại để deploy và boot:

```bash
RAILS_ENV=production
RAILS_MASTER_KEY=replace-with-production-master-key
```

Chỉ cần thêm nếu có điều kiện:

- `KAMAL_REGISTRY_PASSWORD`
- `GITHUB_TOKEN`

Khuyến nghị vận hành:

```bash
RAILS_LOG_LEVEL=info
RAILS_LOG_ENABLED=true
SQL_QUERY_LOG_ENABLED=false
VERBOSE_QUERY_LOGS=false
RAILS_TURBO_PREFETCH=true
SOLID_QUEUE_IN_PUMA=true
```

## Vì sao Redis hiện chưa bắt buộc trong production

Luồng production hiện tại đang dùng:

- `solid_queue`
- `solid_cable`
- `solid_cache`
- SQLite lưu dưới `/rails/storage`

Vì vậy Redis chưa phải dependency bắt buộc để chạy production theo cấu hình hiện tại.

Redis vẫn cần thiết khi:

- bạn vẫn tiếp tục chạy Sidekiq ở staging hoặc production
- bạn chủ động chuyển Action Cable sang Redis
- bạn muốn dùng cache dựa trên Redis thay cho mặc định production hiện tại

## Ghi chú về deploy bằng Kamal

Repository hiện đang giả định rằng:

- `RAILS_MASTER_KEY` được inject như một Kamal secret
- `SOLID_QUEUE_IN_PUMA` đang được bật trong `config/deploy.yml`
- dữ liệu ứng dụng nằm trong volume `ruby_quiz_lab_storage:/rails/storage`
- Docker build mặc định target `amd64`

Luồng deploy điển hình:

1. Copy file env mẫu phù hợp.
2. Thay giá trị mẫu bằng secret thật và thông tin hạ tầng thật.
3. Cấp `RAILS_MASTER_KEY` thông qua `.kamal/secrets` hoặc secret manager.
4. Cập nhật `config/deploy.yml` với server, registry, và proxy thực tế.
5. Chạy `bin/kamal setup`.
6. Chạy `bin/kamal deploy`.

## Các giới hạn hiện tại cần lưu ý

- Chưa có `config/environments/staging.rb` riêng.
- Cấu hình deploy vẫn còn host và registry placeholder.
- Cấu hình SSL và proxy trong production vẫn mới ở dạng comment, chưa có giá trị thực.

## Bước tiếp theo nên làm

1. Tạo `staging.rb` riêng nếu staging cần hành vi khác production.
2. Thay các giá trị placeholder trong `config/deploy.yml` trước khi deploy thật.
3. Chốt rõ staging và production sẽ tiếp tục dùng Sidekiq hay chuẩn hoá hoàn toàn sang Solid Queue.