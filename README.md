# Практическое задание № 4: Миграция Stateful-приложения Mattermost (MySQL -> PostgreSQL)

Репозиторий содержит конфигурации Docker Compose и идемпотентный пайплайн GitHub Actions (ветка `migration`) для переноса мессенджера Mattermost со стека `9.5 + MySQL 8.0` на `12.0.1 + PostgreSQL 15`.

## Структура проекта

- `legacy/docker-compose.yml` - исходный стек Mattermost 9.5 + MySQL 8.0 (общий том `mattermost_data`, сеть `mattermost_network`).
- `legacy/.env.example` - шаблон локальных переменных окружения для запуска legacy-стека.
- `docker-compose.prod.yml` - целевой стек Mattermost 12.0.1 + PostgreSQL 15 (`postgres:15-alpine`).
- `.github/workflows/migration.yml` - идемпотентный пайплайн резервного копирования, миграции через `mattermost/mattermost-pgloader:latest`, переключения стека с `--remove-orphans` и smoke-тестирования `/api/v4/system/ping`.

## Необходимые GitHub Secrets

- `DB_MYSQL_ROOT_PASSWORD`
- `DB_POSTGRES_PASSWORD`
