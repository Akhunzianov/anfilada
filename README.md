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

You need **uv** (Python), **Docker**, and the **Flutter SDK**. Flutter is not in apt in a
usable version — clone it and put it on your PATH:

```bash
git clone https://github.com/flutter/flutter.git -b stable --depth 1 ~/development/flutter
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
