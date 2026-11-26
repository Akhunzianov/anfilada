# Coaching and active-day rewards — local implementation report

Date: 2026-11-26. Branch: `slice/2-rewards-and-vasily`, based on `51174db`.
All changes in this stage are local; nothing was pushed, deployed or merged.
The user subsequently requested removal of the added "more cat" design work.
This report describes the resulting scope.

## What I changed

- `content/expeditions/catalogue.json` and `app/assets/content.json` — two optional
  reasoning steps for the existing postcard case's questions, response-specific
  guidance, shared outfit prices and lifetime active-day milestones.
- `app/lib/features/expeditions/{task_feedback,expedition_tasks,new_puzzles}.dart`
  — Vasily reveals coaching one step at a time, resetting for each question.
  Help does not complete a task or alter rewards.
- `app/lib/features/story/presentation/story_entry.dart` — restored the original
  location choices. The new shared companion card, greeting, illustrated hints,
  wardrobe fitting and purchase/equip reactions were removed at the user's request.
  Pre-existing Vasily appearances remain.
- `app/lib/features/shop/{shop_screen,shop_providers}.dart` — a saving goal for the
  cheapest unowned outfit, with the original avatar and purchase/equip controls.
- `backend/src/anfilada/services/{shop,adventure_game}.py` and
  `backend/src/anfilada/api/routes/shop.py` — shared catalogue pricing, serialized
  spending, conflicting-key rejection and one-time rewards for 3/7 distinct active
  days. Milestones use existing append-only ledger entries; no migration is needed.
- `app/lib/features/expeditions/{activity_calendar,game_model,game_controller,game_widgets}.dart`
  and `app/lib/features/profile/profile_screen.dart` — a weekly activity calendar,
  current daily bonus and lifetime milestones; pending offline estimates are
  distinguished from confirmed awards.
- `app/lib/core/{api_client_stub,guest_transfer}.dart` — persistent one-time demo
  awards and preservation of the destination account's confirmed reward markers
  when importing guest task events. Guest balances and reward markers are not imported.
- `app/lib/l10n/{app_ru,app_en}.arb` — both languages for all new interface text.
- `backend/tests/{test_shop_idempotency,test_shop_economy,test_active_days,integration_shop}.py`,
  `app/test/{active_days,coach_hint,guest_transfer}_test.dart` and
  `tools/test_expedition_content.py` — regression coverage for the changed behavior.
  Existing financial fixtures in `backend/tests/test_adventure_game.py`,
  `app/test/fixtures.dart` and `app/test/shop_test.dart` now use the intended prices.
- `tools/validate_content.py` — bilingual coaching and milestone validation.
- `.github/workflows/backend.yml` — keep the full PostgreSQL suite and explicitly
  run the shop, Redis and backup integration files, which pytest's default filename
  pattern does not discover.
- `docs/adr/0022-vasily-coaching-and-active-days.md`, `docs/vasily-rewards.md` and
  `README.md` — design decisions, limits and a local demo/review guide.

## Out-of-slice edits

The user approved the combined UI/content/economy scope. In addition to slice 2's
profile/reward work, review these paths with their owners:

- Slice 1: the added `app/lib/design/vasily_companion_card.dart` was removed with
  its callers; no existing shared widget signature was changed.
- Slice 6: `content/expeditions/catalogue.json`, `app/assets/content.json`,
  `app/lib/l10n/{app_ru,app_en}.arb`, `tools/{validate_content,test_expedition_content}.py`
  and `.github/workflows/backend.yml`.
- Cross-cutting feature paths: the shop, adventure and story files listed above,
  `app/lib/core/{api_client_stub,guest_transfer}.dart`, their tests, and the docs.
  The shop API now reads the shared catalogue. Adventure state adds
  `active_day_rewards`; update server and client together.

## Verification

Executed locally during implementation, before the subsequent visual removal:

- Backend `uv run pytest -q` — 114 passed on SQLite.
- The same full backend suite against PostgreSQL 16 in WSL — 114 passed.
- PostgreSQL `uv run pytest -q tests/integration_shop.py` — 1 passed; concurrent
  transactions cannot both spend the same funds. The test failed before the lock fix.
- `uv run ruff check .`, `uv run ruff format --check .`, `uv run mypy src` and
  `uv run ruff check src --select S` — clean.
- `uv run python ../tools/check_backend_architecture.py` — clean.
- `uv run python -X utf8 -m pytest ../tools -q --tb=short` — 42 passed.
- Content validation — 0 errors, 104 existing human-review warnings.
- Full `flutter test --concurrency=2 --reporter expanded` — 306 passed.
- After the final guest-transfer adjustment,
  `flutter test test/guest_transfer_test.dart --concurrency=1` — 3 passed.
- `flutter analyze` — no issues.
- Dart formatting and `git diff --check` — clean.
- `flutter build web --release --no-web-resources-cdn` — succeeded.
- Developer-rendered opening, wardrobe and coaching screenshots were inspected.
  Widget coverage also checks the pending calendar in RU/EN at 320px with 1.5x text.
  These are developer checks, not participant testing.

After removing the added visual features:

- `flutter analyze` — no issues.
- Focused Flutter run covering shop, coaching, task feedback, story navigation,
  phone/tablet layouts, themes, original Vasily dialogue, active days and developer
  screenshot export — 38 passed. Log: `app/build/remove-extra-vasily-tests.log`.
- Refreshed opening, wardrobe and hint screenshots were inspected. The original
  location cards/avatar remain; the added greeting, fitting and illustrated hint
  cards are absent.
- Dart formatting and `git diff --check` — clean.
- `flutter build web --release --no-web-resources-cdn` — succeeded; the local
  preview on port 8100 serves the updated files.
- Backend and content files were not changed by the removal; their suites and the
  full Flutter suite were not rerun for this follow-up.

Backend reward tests and new coaching/fitting/calendar tests were exercised in a
failing state before their implementations. The two greeting/fitting tests in
`app/test/vasily_experience_test.dart` were removed together with those canceled
features. The coaching, purchase, story and calendar tests remain. No new
dependency or service was introduced. The web build emits a CupertinoIcons font
family warning; the new UI uses MaterialIcons and its inspected screenshots show
the intended icons. Real-device icon coverage remains a manual review item.

## What a reviewer should look at closely

- The new prices are initial design values, not a measured retention model. Existing
  ownership and wallet entries are preserved. The first bow remains affordable
  after the first valid task and daily bonus.
- Lifetime days use confirmed adventure activity in Moscow time, can be
  nonconsecutive and can qualify from existing accepted history. Explicit sync
  reconciles awards even with no pending events. Opening GET state is read-only.
- Awarded markers come from the ledger response, not the client's estimate.
  Test empty sync, replay, offline recovery and a guest/account transition.
- Check that the original location and wardrobe presentation is restored and
  purchase/equip controls still work. The saving goal remains ordinary text.
- Coaching is bundled text, not an online AI service. Existing answers, sources,
  prerequisites and final artwork reveal order are preserved.

## Not done / follow-ups

- Further coin-bug investigation stopped when the user requested it. The two
  already-tested server purchase fixes were retained.
- Quest administration/invitations, more museums, an external AI assistant and
  additional stories remain outside this agreed implementation stage.
- No real participants, physical mobile devices or production environment were
  used for validation. Pricing and tone need team/audience feedback. Existing
  content-review warnings are not resolved by this change.
- No changes were sent to GitHub. Redis/backup integration tests were not rerun
  during this stage; only their CI invocation was adjusted.

## Suggested review order

1. `4e29783` — purchase conflict handling and PostgreSQL spending lock.
2. `59a433a` — one shared outfit catalogue and longer-term prices.
3. `d45ce36` — bilingual reasoning steps, milestone configuration and validation.
4. `fa52e32` — authoritative lifetime active-day rewards and backend tests.
5. `5cd8247` — initial UI, calendar, local persistence and review docs.
6. Design-removal follow-up — remove the added companion visuals and fitting,
   preserve coaching, saving goals and active-day rewards.
