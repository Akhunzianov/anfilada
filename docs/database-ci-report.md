# What I changed

- `backend/alembic.ini`, `migrations/**`: начальная зафиксированная схема с upgrade/downgrade.
- `backend/src/anfilada/db/migrate.py`, `run_local.py`: применение миграций, явное принятие совпадающей старой схемы без потери данных, отказ при расхождениях. Локальная база пользователя не менялась.
- `backend/tests/conftest.py`: тесты используют заданный URL, в PostgreSQL работают в отдельных схемах и создают таблицы миграциями.
- `backend/tests/test_migrations.py`: выбор движка, round trip, сохранность данных и безопасный отказ при принятии старой схемы. Новые тесты сначала падали, затем прошли.
- `.github/workflows/backend.yml`, `security.yml`, `tools/check_backend_architecture.py`: миграционные и реальные PostgreSQL-проверки, аудит зависимостей, security-линтер, контроль сложности и слоёв импортов.
- `backend/uv.lock`: исправлены четыре найденных advisory обновлением двух существующих транзитивных пакетов. Новых зависимостей нет.
- `README.md`, `docs/database-ci.md`: запуск, миграции, проверки и передача оставшейся половины задач.

# Out-of-slice edits

Работа охватывает назначенные этим этапом БД и CI (slice 6). Минимальные общие изменения: `backend/pyproject.toml` — настройки Ruff, `backend/run_local.py` — вызов миграций вместо create_all, `backend/src/anfilada/db/migrate.py` — CLI. Модели, UI, XP и сетевые пути музейных действий не менялись.

# Verification

- PostgreSQL 16 в отдельном Docker-контейнере: полный набор — 97 passed.
- SQLite: полный набор — 97 passed.
- Проверка архитектуры: 6 passed, рабочее дерево импортов проходит.
- Ruff check и format backend, security-правила, mypy (51 source file) — без ошибок.
- uv audit locked: 54 пакета, известных уязвимостей и adverse statuses нет.
- Новые workflow-файлы разобраны YAML-парсером; git diff --check чистый.
- Flutter не запускался: приложение не изменялось. Результаты CI GitHub для новой ветки не выдаются за локальную проверку.

# What a reviewer should look at closely

Проверить начальную миграцию и её обратный порядок удаления, сравнение схемы перед stamp, изоляцию PostgreSQL-схем. Утвердить стартовый порог сложности 16 и точечные security-исключения. Архитектурный анализ статический, с узким разрешением существующих enum-импортов; он не заменяет review.

# Not done / follow-ups

Redis-лидерборд; защищённое хранение/восстановление/отзыв сессий и rate limiting; перенос гостя и полная синхронизация; размещённый тестовый стенд, деплой, backups и мониторинг — следующему участнику. Подробное разделение — в `database-ci.md`. Внешний LLM-review/Codacy не подключался: нужны решение владельца и права сервиса. PR #13 не требуется сливать для инфраструктурной ветки; approval и merge не выполнялись.

# Suggested upstreaming order

1. Миграции, CLI и тесты сохранности данных.
2. Тестовая фикстура и PostgreSQL CI.
3. Security/architecture/complexity checks, исправленный lockfile и инструкции.
