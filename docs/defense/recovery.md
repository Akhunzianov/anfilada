# Восстановление сервера · 20.12.2026

Проверка команды в изолированном окружении на Ubuntu. Docker Engine 29.9.2, Compose 5.6.1, PostgreSQL 16 Alpine, Redis 7 Alpine. Использованы исходники API и скрипт поставки из версии 0.1.1. Запуск с нуля в отдельной копии без прежних томов, настроек и базы. Контейнер API слушал только 127.0.0.1:18376.

| Проверка | Ожидание | Получено |
|---|---|---|
| `tools/server.sh up` | Готовность API, пустой профиль | /health и /ready вернули 200, создан тестовый аккаунт |
| Дважды отправили один правильный ответ | Одна запись, 50 опыта и 10 монет | 1, 50, 10 |
| `tools/server.sh backup`, проверка SHA-256, `tools/server.sh update` | Данные сохранены после обновления | Сумма совпала, 1, 50, 10 |
| Восстановили архив в новую базу, переключили API и вошли заново | Можно войти, прежний баланс | Оба эндпоинта готовы, 1, 50, 10 |
| Повторили тот же запрос после восстановления | Нет второго начисления | 1, 50, 10 |

Для повтора используйте отдельное тестовое окружение по [инструкции](../deployment.md). Зарегистрируйте тестового игрока через `POST /auth/register`. В `POST /adventures/sync` передайте одно событие с task_id `postcard-museum-portrait`, answers `[1]`, текущим временем UTC и новым UUID. При повторе отправляйте тот же объект целиком. Сверяйте количество событий, xp и coins через `GET /adventures/state`.

В каталоге этой тестовой копии после создания резервной копии выполните:

```bash
export ANFILADA_ENV_FILE=backend/server.env
project=${ANFILADA_COMPOSE_PROJECT:-anfilada-api}
compose() { docker compose -p "$project" --env-file "$ANFILADA_ENV_FILE" -f docker-compose.staging.yml -f docker-compose.api.yml "$@"; }
dump=$(ls -t backups/api-*.dump | head -1)
sha256sum -c "$dump.sha256"
compose exec -T db createdb -U anfilada restored
compose exec -T db pg_restore -U anfilada --exit-on-error -d restored < "$dump"
```

Переключите только имя базы в конце ANFILADA_DATABASE_URL в тестовом backend/server.env с anfilada на restored. Выполните `compose up -d --wait --no-deps api` и `tools/server.sh check`. Войдите через `POST /auth/login` и повторите проверку события. Для возврата к исходной базе восстановите прежнее имя и пересоздайте API той же командой.

Фрагмент журнала без данных входа (события, опыт, монеты):

```text
initial 1 50 10
replay 1 50 10
backups/api-20261220T135208Z-875096.dump: OK
http://127.0.0.1:18376/health OK
http://127.0.0.1:18376/ready OK
after update 1 50 10
http://127.0.0.1:18376/health OK
http://127.0.0.1:18376/ready OK
restored login 1 50 10
restored replay 1 50 10
```
