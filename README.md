# Anfilada — draft repository

Gamified museum visiting in Saint Petersburg: somewhere between an RPG and Duolingo.
The first module is the State Hermitage Museum.

> **This is the draft repository.** Agents work here, history is allowed to be messy, and
> all AI guidance lives here. The graded repository is `anfilada`, which humans commit to
> exclusively. See `docs/adr/0005-two-repo-workflow.md`.

**If you are an AI agent, read [`AGENTS.md`](AGENTS.md) first.**

## Layout

```
app/        Flutter client (Riverpod, go_router, Drift)
backend/    FastAPI + SQLAlchemy 2.0 + Postgres, Redis for leaderboards
content/    Bilingual YAML course content + JSON Schemas, validated in CI
tools/      Content validator, commit-balance report
docs/       ADRs, agent guides, demo script
```

## Getting started

### One-time: prerequisites

You need **uv** (Python), **Docker**, and the **Flutter SDK**. Flutter is not in apt in a
usable version — clone it and put it on your PATH:

```bash
git clone https://github.com/flutter/flutter.git -b stable --depth 1 ~/development/flutter
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.zshrc   # or ~/.bashrc
exec $SHELL
flutter --version        # expect 3.47.x or newer
```

The app is developed against **Flutter 3.47.5 / Dart 3.13.4**. Older versions will fail
to compile: the code uses `Color.withValues()` and `CardThemeData`, which are recent.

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
uv run uvicorn anfilada.main:app --reload    # http://localhost:8000/docs

# Tests, lint, types
uv run pytest -q
uv run ruff check . && uv run ruff format --check .
uv run mypy src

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

## How the work is divided

Six vertical slices, one owner each, every slice spanning app and backend so nobody is
blocked and everybody has code they can defend. The table is in
[`docs/agents/02-slices-and-ownership.md`](docs/agents/02-slices-and-ownership.md).

## Things that are easy to get wrong

- **Offline is a hard requirement**, not a polish item. The museum has no usable signal.
- **XP is server-authoritative and append-only.** The client sends events, never amounts.
- **All content is bilingual.** A missing translation fails CI.
- **Never invent a fact about the Hermitage.** Cite a source or leave it empty.
- **The current content is placeholder** and marked `verified: false`. Do not demo it as
  real material.

## Sprint demos

Demos every 2–3 weeks are the deliverable. [`docs/demo-script.md`](docs/demo-script.md)
defines what must be clickable next; rehearse it against a release build with the server
switched off.
