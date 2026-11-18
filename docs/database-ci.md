# База данных и проверки CI

## Что входит в этот этап

Ветка `codex/database-ci-foundation` добавляет миграции Alembic, настоящие PostgreSQL-тесты и автоматические проверки качества/безопасности. Это инфраструктурная половина оставшихся задач. Изменения интерфейса PR #13 не копируются и не требуют слияния для этой ветки.

## Новая база

Из `backend/`, после настройки `.env`:

```sh
uv sync --frozen
uv run python -m anfilada.db.migrate
uv run python -m anfilada.seed
uv run uvicorn anfilada.main:app --reload
```

Команда читает `ANFILADA_DATABASE_URL`. Поддерживаются PostgreSQL и локальный SQLite. `run_local.py` тоже применяет миграции перед запуском. Миграция `0001` содержит зафиксированные таблицы, ограничения и индексы; она не импортирует текущие ORM-модели. Повторный upgrade не удаляет данные.

Для следующих изменений моделей:

```sh
uv run alembic revision --autogenerate -m "describe schema change"
# Review upgrade/downgrade before applying.
uv run alembic upgrade head
uv run alembic check
```

Начальная миграция обратима, но `downgrade base` удаляет все таблицы приложения. Выполнять её можно только на одноразовой тестовой базе. В реальной базе откат требует отдельного плана и резервной копии.

## Существующая база, созданная через create_all

Сначала остановить запись и сделать резервную копию. Для SQLite копировать закрытый файл базы; для PostgreSQL использовать `pg_dump` и отдельно проверить восстановление копии. Затем с URL именно этой базы:

```sh
uv run python -m anfilada.db.migrate --adopt-existing
```

Без флага команда отказывается принимать старую базу. С флагом Alembic сравнивает её схему с моделями, включая индексы и ограничения. При различиях команда отказывается ставить отметку версии: нужна отдельная проверенная миграция, а не удаление данных. При полном совпадении ставится `0001`, данные остаются. Принятие старой схемы автоматически разрешено только пока head — `0001`; последующие версии потребуют отдельного плана перехода. Текущая `backend/local.db` при разработке не изменялась.

## Настоящие PostgreSQL-тесты

Раньше фикстура игнорировала переменную URL и всегда создавала SQLite. Теперь она использует заданный движок. Для каждого PostgreSQL-теста создаётся уникальная схема `test_<uuid>`, миграции применяются в ней; в конце удаляется только эта схема. У роли тестовой базы должно быть право CREATE SCHEMA. Не указывать production URL.

```sh
docker run -d --name anfilada-ci-postgres -p 127.0.0.1:55432:5432 \
  -e POSTGRES_USER=anfilada -e POSTGRES_PASSWORD=anfilada_test \
  -e POSTGRES_DB=anfilada_test postgres:16-alpine
# Wait for pg_isready, then, from backend/:
ANFILADA_DATABASE_URL=postgresql+psycopg://anfilada:anfilada_test@127.0.0.1:55432/anfilada_test uv run pytest -q
```

В PowerShell переменная задаётся через `$env:ANFILADA_DATABASE_URL='...'`. Без переменной тесты используют SQLite в памяти. В обоих случаях схема создаётся миграциями. Тесты проверяют выбор движка, round trip миграций, отсутствие расхождения с ORM, сохранность данных и отказ принимать несовпадающую старую схему. CI повторяет полный набор на PostgreSQL 16.

## Автоматические проверки

- Ruff и mypy — стиль и типы. C901 блокирует функции со сложностью выше 16: это текущий максимум, без рефакторинга чужой логики.
- `tools/check_backend_architecture.py` проверяет направления импортов: модели не зависят от API/сервисов/схем, сервисы — от API, схемы — от ORM и БД. Для уже используемых enum разрешены только конкретные имена; ORM-классы в том же модуле остаются запрещены. Проверяются также относительные и вложенные импорты. Динамические импорты эта проверка не анализирует.
- `security.yml` запускает `uv audit --locked` и security-правила Ruff на push/PR и раз в неделю. Нет секретов, внешнего LLM или платного сервиса; permissions ограничены чтением репозитория.
- Исключения security-линтера точечные: случайный выбор вопроса, публичная строка `bearer`, dev JWT default и проверяемый внутренний assert. Dev JWT default не считается безопасной production-конфигурацией.
- Обновлены существующие транзитивные зависимости dnspython 2.8.0 → 2.9.2 и opentelemetry-api 1.45.0 → 1.45.2: аудит находил четыре advisory, после обновления — ноль.

Локальные команды из `backend/`:

```sh
uv run ruff check .
uv run ruff format --check .
uv run ruff check src --select S
uv run mypy src
uv run python ../tools/check_backend_architecture.py
uv run pytest ../tools/test_backend_architecture.py -q
uv audit --locked --preview-features audit-command
```

Источники: [Alembic autogenerate](https://alembic.sqlalchemy.org/en/latest/api/autogenerate.html), [Alembic stamp](https://alembic.sqlalchemy.org/en/latest/api/commands.html), [uv audit](https://docs.astral.sh/uv/reference/cli/#uv-audit).

## Передача следующему участнику

Оставшиеся три блока:

1. Redis-лидерборд: серверные результаты, место пользователя, UI, восстановление кеша из авторитетных данных. Redis уже предусмотрен compose; клиент не присылает баланс XP.
2. Аккаунты и прогресс: защищённое хранение токенов, восстановление пароля, отзыв сессий, rate limiting, перенос гостя в аккаунт и большие очереди/отклонённые события синхронизации. Проверить production JWT/CORS.
3. Размещённый тестовый стенд: сайт + API + PostgreSQL, автоматизация деплоя, резервные копии с проверкой восстановления и мониторинг. Для Codacy/AI-review понадобится отдельное решение владельца репозитория о сервисе и доступах.

Отдельные известные вопросы из PR #13: память панорам, кодировка Windows-тестов и редактура контента. Их этот этап не закрывает.
