# Анфилада · команда №14

Школьник или дошкольник со взрослым приходит в Эрмитаж. С чего начать и что рассмотреть вместе? Кот Василий предлагает короткое расследование, указывает зал и просит найти деталь на настоящей картине. Семья получает подсказку при ошибке, собирает улики и может продолжить экскурсию после перерыва. **«Я дома»** открывает отдельные одиночные задания. Оба режима доступны гостю на русском и английском.

**[Скачать Android Preview 0.2.0+3](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.2.0/Anfilada-0.2.0-preview.apk) · [Офлайн-экскурсия 0.1.1 за 59 секунд](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.1.1/airplane-preview.mp4) · [Повторить за 3 минуты](docs/defense/preview.md) · [Запустить локально](#локальный-запуск)**

**[Что нового в 0.2.0](https://github.com/Akhunzianov/anfilada/releases/tag/preview-0.2.0)** · В «Битвах» выберите «Реставратор» или «Вспышка», затем «Вызови Василия». Все шесть форматов работают без сети. Если уже установлена Preview 0.1.1, выберите «Обновить». Для живых дуэлей с друзьями используйте сетевой клиент или [отдельную учебную сборку по USB](docs/android-preview-release.md).

## Проверка на защите

**[Проверки 0.2.0 на Android 15](docs/android-preview-release.md)** · В авиарежиме обновили Preview с 0.1.1 до 0.2.0 на эмуляторе. Уровень 2 и награды сохранились. В отдельной учебной версии гость на Android сыграл с гостем в браузере через локальный сервер. Завершены пять раундов, приняты все десять ответов.

**[Запись и журнал Preview 0.1.1](https://github.com/Akhunzianov/anfilada/releases/tag/preview-0.1.1)** · 20.12.2026 · эмулятор Android 15 (API 35, x86_64) · Flutter release, гость · [коммит 241d44c](https://github.com/Akhunzianov/anfilada/tree/241d44c898c98bbe5573cb785b11478afb426f51). В [отчёте](docs/defense/preview.md) есть SHA-256 APK и время каждого шага. Независимый прогон на физическом телефоне пока не документирован.

1. **Начать маршрут.** «Я в музее» → «Открытка без подписи» → цифра 1 на карте → портрет в зале 249. [Путь семьи до задания](#путь-семьи).
2. **Отключить сеть.** В авиарежиме ошибиться, прочитать подсказку, ответить верно и нажать «Следующее задание». Вопрос, проверка и награда доступны локально.
3. **Полностью остановить приложение** и без сети снова выбрать «Я в музее». На карте остались **1 улика из 4, 50 опыта и 10 монет**. Можно открыть уровень 2. [Журнал Android](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.1.1/android-preview.txt) подтверждает смену процесса при отключённой сети.

[Схема хранения и синхронизации](#где-хранится-результат) · [Все схемы в PDF](docs/defense/diagrams/Anfilada.pdf) · [Восстановление сервера](docs/defense/recovery.md)

| Что ещё показать | Что проверено и где проходит граница |
| --- | --- |
| Telegram Mini App | [Имитатор в браузере Ubuntu](docs/defense/README.md#telegram-mini-app) на веб-сборке 0.1.0+1. Сработали ready, expand, смена темы и возврат. Запуск из бота на телефоне и вход через Telegram не подтверждены. |
| Живая дуэль в сетевой версии | [Читать матч могут только участники](docs/defense/access.md#duels). При обрыве игрок видит предупреждение и кнопку повтора, ответы заблокированы. У соперника таймер идёт. После подключения приходит актуальный раунд или итог. |
| Открытый показ | Для демонстрации используем запись задания без музейных изображений. Preview включает 17 репродукций с [указанием источников](https://github.com/Akhunzianov/anfilada/releases/download/preview-0.2.0/CREDITS.txt). Панорамы, план и фото залов исключены. [Основания и ограничения по материалам](docs/defense/access.md#media). |

## Локальный запуск

Для текущего кода из корня клона нужны Flutter 3.50.0, Python 3.12 и браузер. На первом запуске нужна сеть для зависимостей. В Windows замените `python3` на `py -3`.

```bash
cd app
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run
cd ..
python3 tools/offline_demo.py --root app/build/web --port 8126
```

Откройте [127.0.0.1:8126](http://127.0.0.1:8126/), дождитесь «Из кэша» и выберите музей. Это полная учебная версия с локальным сервером раздачи файлов. [Как проверить перезапуск вкладки и собрать прежнюю версию](#запуск-музейного-демо).

## Учебная сборка с панорамами

**Демо от 19.12.2026** · [клиент 0.1.0+1, 25d1ed2](https://github.com/Akhunzianov/anfilada/tree/25d1ed2f3afd316c411dd8c4d329849bb9fc6d55)

[Запись предыдущей проверки Android](docs/defense/airplane.mp4) · [Ключевые кадры до и после остановки](docs/defense/README.md#android)

**Поиграть на Android.** В материалах команды откройте файл `Anfilada-25d1ed2.apk`, выберите «Установить» → «Открыть» → «Я в музее». Для домашней панорамы выберите «Я дома» → «Вернуться к предыдущему приключению» → «Тайник Василия» → уровень 1. Пользуйтесь стрелками под панорамой. Интернет, сервер и регистрация для этих заданий не нужны. [Собрать из исходников](#запуск-музейного-демо) · [Проверки](docs/defense/README.md) · [Данные и права](docs/defense/access.md)

Полный ролик `Anfilada-demo.mp4` с панорамами и APK предназначены для учебного показа и передаются отдельно. В Git лежат демонстрация музейной задачи без репродукций и инструкции. Нативный клиент собран из указанной версии с обновлением Android Gradle Plugin до 9.1.1. Исправление доступа к дуэлям проверено отдельно на сервере.

## Быстрый запуск и обновления

| Задача | Действие |
| --- | --- |
| Посмотреть демо | В материалах команды откройте `Anfilada-demo.mp4` (1:14). 00:03 · В музее, 00:27 · Домашняя панорама, 00:47 · Гардероб, 00:54 · Авиарежим. Маршруты записали на эмуляторе Android 15. Гардероб показан на тестовом профиле. |
| Запустить API, PostgreSQL и Redis | `./tools/server.sh up` на Linux с Docker Compose. Проверить [готовность](http://127.0.0.1:8000/ready). |
| Обновить API после слияния в main | `git pull --ff-only origin main && ./tools/server.sh update` из чистой ветки main. Перед миграциями скрипт сохраняет копию БД. |
| Выпустить APK | [Preview и учебная версия USB](docs/android-preview-release.md) собираются в GitHub Actions. Подпись выполняется локально постоянными ключами. |

[Настройка сервера, обновления, восстановление и выпуск Android](docs/deployment.md)

## Дело «Открытка без подписи»

Три GIF собраны из последовательных снимков экрана одного прогона. Верхняя полоса стенда показывает начало SHA-256 файла приложения и результат запроса к локальному серверу. Это проверка в браузере с окном 412 × 900. Это отдельный опыт с остановкой локального HTTP-сервера. Авиарежим проверен в эмуляторе Android 15.

| 1 · Найти зал | 2 · Рассмотреть портрет | 3 · Продолжить после закрытия |
| --- | --- | --- |
| [![Выбор дела и путь в зал 249](docs/defense/route.gif)](docs/defense/route.gif) | [![После остановки сервера неверная версия даёт подсказку, верная приносит улику](docs/defense/answer.gif)](docs/defense/answer.gif) | [![До и после закрытия вкладки доступен второй уровень](docs/defense/resume.gif)](docs/defense/resume.gif) |
| Гость выбирает музей и начинает с портрета. До старта 0 улик. | Сервер остановлен. Ответ «Рядом со шляпой» даёт подсказку. Верный ответ приносит 50 опыта и 10 монет. | В новой вкладке гость выбирает музей. Сохранены 1 из 4 улик и награда. Открывается «Кто-то встал из-за стола?». |

## Путь семьи

[Пять схем одним PDF](docs/defense/diagrams/Anfilada.pdf) · [Интерактивная версия со справочником таблиц](docs/defense/diagrams/index.html) (скачайте HTML и откройте в браузере без сети).

![Василий ведёт по основному приключению. Если хочется других заданий, можно выбрать дополнительный маршрут.](docs/defense/diagrams/journey.png)

## Где хранится результат

![Уровень 1 пройден. После перезапуска на том же устройстве доступен уровень 2.](docs/defense/diagrams/offline.png)

В [Preview](docs/defense/preview.md) гость продолжает на том же устройстве. После возвращения сети его прогресс остаётся локальным.

В [сетевой сборке](docs/local-network-demo.md) игра при запуске восстанавливает сессию или создаёт гостевой профиль, как только сервер доступен. Можно сразу начать маршрут даже без сети. Сохранённые ответы отправляются автоматически, а сервер рассчитывает награды. Чтобы сыграть с другом, откройте **«Битвы»** и создайте матч или введите код.

**«Профиль» → «Создать аккаунт»** добавляет почту и пароль тому же игроку. История битв, подтверждённые награды и покупки сохраняются. Маршрут и рисунки остаются на устройстве. Вход в уже существующий аккаунт переключает игрока без объединения профилей.

### Как устроено приложение

![Flutter использует встроенные материалы и локальные хранилища. FastAPI проверяет сессию и ответы, записывает начисления в PostgreSQL и получает рейтинг через Redis.](docs/defense/diagrams/architecture.png)

<details>
<summary>Как связаны таблицы и откуда берутся баланс, наряды и достижения?</summary>

![Один игрок связан с посещениями, событиями, начислениями и участием в дуэлях.](docs/defense/diagrams/database.png)

У игрока может быть много записей в журнале. [Баланс](backend/src/anfilada/services/ledger.py) получается суммированием по валюте. [Магазин](backend/src/anfilada/services/shop.py) определяет владельца наряда по записи о покупке. Выбранный предмет хранится в `user.equipped_skin`. [Достижения](app/lib/features/expeditions/game_controller.dart) игра вычисляет по истории задач. В [справочнике](docs/defense/diagrams/index.html) на вкладке «Таблицы» можно посмотреть связи и поля таблиц. [Миграция 0004](backend/migrations/versions/0004_guest_identity.py) добавляет связь гостевого ключа с игроком. При регистрации ключ отзывается, а идентификатор игрока сохраняется.

</details>

<details>
<summary>Почему потеря ответа сервера не приводит к двойной награде?</summary>

![Повтор запроса после обрыва связи. Сервер уже принял событие, поэтому при повторе возвращает тот же баланс.](docs/defense/diagrams/sync.png)

После восстановления сети или возврата в приложение синхронизация запускается автоматически и для гостя, и для игрока с аккаунтом. Приложение отправляет до 100 ответов приключения за запрос. Если подтверждение не пришло, запись остаётся в очереди. При повторе у неё тот же идентификатор. Сервер проверяет событие и отдельно проверяет, не выдавалась ли награда за эту задачу или период. Если ответ отклонён, клиент сохраняет его отдельно и снимает с отправки.

[Проверка очереди Flutter](app/test/expedition_persistence_test.dart) · [Повторная отправка через API](backend/tests/test_adventure_game.py) · [Ограничения уникальности](backend/src/anfilada/models/ledger.py)

</details>

[Выбор маршрута](app/lib/features/expeditions/expedition_plan.dart) → [сохранение шага](app/lib/features/story/application/story_progress.dart) и [запись события](app/lib/features/expeditions/game_controller.dart) → [серверная проверка](backend/src/anfilada/services/adventure_game.py). Локальный шаг позволяет продолжить игру без ожидания сети. При смене устройства он не восстанавливается из одного лишь баланса. [Как устроен обмен и что происходит при сбое](docs/defense/access.md)

## Запуск музейного демо

### Android

На Android 7.0 и новее откройте APK через приложение «Файлы». Если система просит разрешение на установку из этого источника, дайте его только для доверенного файла и отзовите после установки. На устройстве с другой подписью того же пакета используйте отдельное тестовое устройство, чтобы сохранить старые данные. SHA-256 в [журнале](docs/defense/checks.txt). Подпись тестовая. На защите проверяли Android 15 x86_64 в эмуляторе.

### Веб-версия и подготовка исходников

Нужны Git, Python 3.12, Flutter 3.50.0 с Dart 3.14.0 и браузер с Service Worker. Для первой сборки нужны сеть и пакеты Flutter. Для этого сценария не нужны Docker, ключи, аккаунт и FastAPI. Из корня репозитория с этим README выполните команды ниже. Они извлекают записанную версию клиента в отдельную папку, сохраняя текущие файлы.

```bash
set -e
demo=$(mktemp -d)
git archive 25d1ed2f3afd316c411dd8c4d329849bb9fc6d55 app | tar -xf - -C "$demo"
(
  cd "$demo/app"
  flutter pub get --enforce-lockfile
  flutter gen-l10n
  dart run build_runner build
  flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run
)
python3 tools/offline_demo.py --root "$demo/app/build/web" --port 8126
```

Откройте [локальную страницу](http://127.0.0.1:8126/) в обычном окне. Дождитесь «Из кэша» и двух вариантов игры. Откройте задание в зале 249 по схеме выше. **Остановите сервер через Ctrl+C**, решите задание, нажмите «Следующее задание» и закройте вкладку. Откройте тот же адрес в том же профиле браузера. Выберите музей и проверьте уровень 2. [Точные ответы и восстановление при ошибках](docs/defense/README.md)

Стенд загружает весь каталог, включая изображения, план и 23 панорамы. Первый запуск требует места под кэш. В отдельных Android WebView декодер может отклонить широкую текстуру. Для просмотра на Android используйте нативный APK. Для других сценариев используйте [обычную локальную сборку](#local-web-preview). Не выкладывайте полную сборку без проверки прав. **В публичном репозитории уже есть панорамы с ограничением на распространение.** [Перечень материалов и границы показа](docs/defense/access.md#media)

### Собрать APK самостоятельно

Используйте тот же терминал после остановки веб-стенда. Для сборки нужны JDK 17, Android SDK с платформами 35 и 36, Build Tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1 и доступ к репозиториям Gradle. Для Flutter 3.50.0 в этом снимке поднимаем Android Gradle Plugin с 9.1.0 до 9.1.1. В рабочем дереве правка уже внесена.

```bash
(
  cd "$demo/app"
  sed -i 's/version "9.1.0"/version "9.1.1"/' android/settings.gradle.kts
  flutter build apk --release --no-pub
  sha256sum build/app/outputs/flutter-apk/app-release.apk
)
```

[Сценарий проверки после установки](docs/defense/README.md#android). Другой локальный ключ подписи меняет хеш APK.

## Материалы для проверки

| Критерий | Что проверить | Подтверждение |
| --- | --- | --- |
| Пользовательский сценарий | Ошибка ведёт к подсказке, правильный ответ открывает следующий шаг | [Ответ в зале](docs/defense/answer.gif) · [Обход закрытого зала](app/test/guided_museum_test.dart) |
| Архитектура | Разделение маршрута, события и начисления | [Схема](#где-хранится-результат) · [Решение и компромиссы](docs/adr/0014-field-expeditions-and-rewards.md) |
| Корректность | Без сервера прогресс сохраняется. Повтор синхронизации не удваивает награду | [Перезапуск](docs/defense/resume.gif) · [Тест очереди](app/test/expedition_persistence_test.dart) |
| Проверяемость | Команды, версии и результаты по слоям | [Протокол](docs/defense/README.md) · [CI контента](https://github.com/Akhunzianov/anfilada/actions/runs/49998401207) |
| Сборка и запуск | Установка APK и запуск из исходников | [Запуск](#запуск-музейного-демо) · [Android](docs/defense/README.md#android) · [Стенд Telegram](docs/defense/telegram.jpg) |
| Доступ и данные | Чужая дуэль закрыта для чтения. Что видят игроки при обрыве | [Границы доступа и источники](docs/defense/access.md) · [Регрессионный тест](backend/tests/test_battles.py) |

## Developer guide

## Layout

```
app/        Flutter client (Riverpod, go_router, Drift)
backend/    FastAPI + SQLAlchemy 2.0 + Postgres, Redis for leaderboards
content/    Bilingual YAML course content + JSON Schemas, validated in CI
tools/      Content validator, commit-balance report
docs/       ADRs, product and process notes, demo script
```

## Getting started

Organizer quest editor, invitations and offline participation:
[`docs/organizer-quests.md`](docs/organizer-quests.md).

Step-by-step hints, wardrobe saving goals and active-day rewards:
[`docs/vasily-rewards.md`](docs/vasily-rewards.md).

Local account/session security, Redis leaderboard, batch sync and prepared staging:
[`docs/local-followups.md`](docs/local-followups.md). This continuation is based on PR #14;
no public deployment is implied.

The app now opens with **At the museum / At home**, followed directly by a guided
story. You can play both first chapters without a server or an account. Exit the
story to reach the profile, wardrobe and optional standalone activities. See
[`docs/demo-script.md`](docs/demo-script.md) for the current presentation sequence and
[`ADR 0013`](docs/adr/0013-story-first-experience.md) for the navigation/progress rules.

### One-time: prerequisites

For the full development stack use **uv** (Python), **Docker**, and the **Flutter SDK**. Flutter is not in apt in a
usable version — clone it and put it on your PATH:

```bash
git clone https://github.com/flutter/flutter.git -b 3.50.0 --depth 1 ~/development/flutter
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.zshrc   # or ~/.bashrc
exec $SHELL
flutter --version        # CI uses 3.50.0; use 3.50.x or newer locally
```

The app requires **Flutter 3.50.0 or newer**. CI pins 3.50.0 and enforces the committed
dependency lockfile. Material and Cupertino widgets use the official standalone
`material_ui` and `cupertino_ui` packages, including their localisation delegates.

`flutter doctor` will complain about Android, Chrome and Linux desktop. You do not need
any of them to start — the web target works with nothing else installed. When you do want
them:

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev  # Linux desktop
sudo snap install chromium                                                    # flutter run -d chrome
# Android: install Android Studio, then set ANDROID_HOME
```

### Day to day

```bash
# Infrastructure
docker compose up -d

# Backend
cd backend
uv sync
cp ../.env.example .env        # then edit ANFILADA_JWT_SECRET
uv run python -m anfilada.db.migrate # fresh DB: apply Alembic schema
uv run python -m anfilada.seed
uv run uvicorn anfilada.main:app --reload    # http://localhost:8000/docs

# Tests, lint, types
uv run pytest -q
uv run ruff check . && uv run ruff format --check .
uv run mypy src
uv run python ../tools/check_backend_architecture.py

# Content validation
uv run python ../tools/validate_content.py

# App — runs against the stub client with no backend needed
cd ../app
flutter pub get
flutter gen-l10n        # required: lib/l10n/app_localizations.dart is generated, not committed
dart run build_runner build   # required: generate the Drift SQLite schema
flutter analyze && flutter test
flutter run -d web-server --web-port 8088    # then open http://localhost:8088
```

For existing databases, migration adoption and real PostgreSQL tests, see
[`docs/database-ci.md`](docs/database-ci.md). Do not delete a database to update its schema.

`flutter gen-l10n` is not optional — the generated localisation files are deliberately
gitignored so that six people editing `.arb` files do not collide. If you see
`Target of URI doesn't exist: 'l10n/app_localizations.dart'`, you skipped this step.

The Drift schema is generated from `app/lib/core/storage/database.dart`. Generated
`.g.dart` files are also ignored; rerun `dart run build_runner build` after changing
tables or after a fresh checkout. The web SQLite assets are bundled in `app/web/`;
their versions and checksums are recorded in `app/web/drift-assets.md`.

To point the app at a real backend, pass
`--dart-define=ANFILADA_SERVER=http://localhost:8000` to `flutter run` or the build
command. On the Android emulator the host is `10.0.2.2`, not `localhost`.

## What we are building

[`docs/prd.md`](docs/prd.md) is the product definition: the core loop, what is in scope,
what we have explicitly declined, and the open questions. Read it before proposing a
feature. The architecture decisions behind it are in [`docs/adr/`](docs/adr/).

## How the work is divided

Six vertical slices, one owner each, every slice spanning app and backend so nobody is
blocked and everybody has code they can defend. The table is in
[`docs/slices-and-ownership.md`](docs/slices-and-ownership.md).

## Things that are easy to get wrong

- **Offline is a hard requirement**, not a polish item. The museum has no usable signal.
- **XP is server-authoritative and append-only.** The client sends events, never amounts.
- **All content is bilingual.** A missing translation fails CI.
- **Never invent a fact about the Hermitage.** Cite a source or leave it empty.
- **Museum content still needs human review** where marked `verified: false`. Keep the warning visible.

## Sprint demos

Demos every 2–3 weeks are the deliverable. [`docs/demo-script.md`](docs/demo-script.md)
defines what must be clickable next; rehearse it against a release build with the server
switched off.

### Museum expeditions and rewards

The museum adventure now starts with Vasily choosing an interest, current room and
visit length. Field tasks keep painting previews off the phone. Home adds battles,
curation and colour mixing, with a separate daily adventure. See
[the expedition demo](docs/expeditions-demo.md) and
[the reward and offline design](docs/adr/0014-field-expeditions-and-rewards.md).

The [expanded adventure catalogue](docs/new-adventure-content.md) includes a connected
five-clue postcard case in both modes, a three-puzzle **What changed?** home chapter,
a discovery notebook and museum visit postcards. Museum guidance supports saved
detours and resuming the original visit. Notebook entries open the whole artwork and
reward-free practice. See the [playtest script](docs/playtest-guided-adventure.md).

After solving a level, Vasily shares a related fact in a collapsible panel. The
[current set of 20 bilingual facts](docs/vasily-facts.md) covers all 57 task IDs,
with expandable museum-source attribution and no extra reward or required action.

[Connected adventures](docs/connected-adventures.md) add an evolving case board,
two guided opening leads, museum-to-home epilogues, Vasily's collection room and
anonymous friend puzzles. Friend links require a reachable website for other devices;
the local preview is not public hosting.

### Local web preview

Build in `app/` with `flutter build web --release --no-web-resources-cdn`, then run
`python3 tools/preview_web.py` from the repository root. Open
<http://127.0.0.1:8099/>. This loopback-only helper disables stale preview caching;
refresh after a rebuild. A build without `ANFILADA_SERVER` uses the demo client.

Personal postcards, short adventures, Vasily’s theories, optional local narration and room arrangement: [try them](docs/personal-adventures.md).

The reference postcard case now connects earned clues to the next dialogue and an animated reveal. See [developer review](docs/connected-case-review.md) and the [prepared playtest](docs/playtest-guided-adventure.md).

The [pixel companion demo](docs/pixel-companion-demo.md) adds original resource
artwork, optional greetings for Vasily and a less crowded profile/reward layout.
