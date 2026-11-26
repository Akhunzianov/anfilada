# Organizer quests — local implementation report

Date: 2026-11-26. Branch: `slice/2-rewards-and-vasily`.
The first version requested by the user is implemented locally. Nothing was pushed.

## What I changed

- `backend/src/anfilada/models/organized.py` and migration
  `backend/migrations/versions/0003_organized_quests.py`: persistent drafts, frozen
  releases and account enrollments. Both upgrade and downgrade are exercised by
  the existing migration round-trip/metadata tests.
- `backend/src/anfilada/{schemas,services,api/routes}/organized.py`: validated
  bilingual drafts, ordered catalogue selections, owner-only editing/publication,
  opaque invitations, enrollment, answer validation and aggregate results.
- `backend/src/anfilada/services/adventure_game.py`: accepts an internal frozen
  catalogue when validating a published quest. Existing reward keys and ledger are
  reused; the API does not accept user-supplied reward values or frozen catalogues.
- `backend/tests/test_organizer.py`: permissions, cross-owner access, input and
  prerequisite validation, revision conflicts, frozen versions, replay-safe rewards
  and aggregate completion counts. The initial three tests failed before implementation.
- `app/lib/features/organizer/{organized_store,organizer_screen}.dart`: editor,
  reward-free preview, code download, offline saved runs and manual outbox sync.
  Checkpoints are persisted before advancing; account changes reject late replies.
- `app/test/organized_test.dart`: six checks covering RU/EN preview without writes,
  server progress reconciliation, failed sync, account switching and offline resume.
- Shared wiring: `app/lib/core/api_client.dart`, `app/lib/core/router.dart`,
  `app/lib/features/profile/profile_screen.dart`, `backend/src/anfilada/main.py`,
  `backend/src/anfilada/models/__init__.py`, `backend/src/anfilada/core/config.py`
  and `.env.example`. Existing authentication/refresh and app footer are reused.
- `app/lib/l10n/{app_ru,app_en}.arb`: translations for the complete organizer flow.
- `README.md`, `docs/organizer-quests.md` and ADR 0023: setup, walkthrough and limits.

## Out-of-slice edits

The requested feature spans the existing slices. Shared/slice 1 edits are additive
API-client methods and two routes in `app/lib/core/{api_client,router}.dart`. Slice 2
owns the profile entry. Slice 6 edits are the new migration, both ARB files,
`.env.example` and documentation. Backend `main.py`, model registration and config
changes are explicitly listed above. New organizer feature/model/schema/service/test
files and the adventure validation hook should be reviewed by the app/backend owners.
No dependency, infrastructure service or existing task content was added or changed.

## Verification

- Full backend suite on SQLite: **118 passed**.
- Full backend suite on PostgreSQL 16 in WSL: **118 passed**, including the new
  migration and the existing downgrade/upgrade/metadata checks.
- Ruff check and format check: clean. Mypy: clean, 62 source files.
- Backend import-boundary check: clean.
- Content validator: 0 errors, 104 existing human-review warnings.
- Flutter analyzer: no issues.
- Initial full Flutter run: 310 passed, one new offline-resume test failed because
  it tapped before the layout after scrolling. Added a frame-settle and an explicit
  hit-test assertion without weakening the persistence assertions. All six tests
  in `organized_test.dart` then passed; the developer screenshot-export test passed
  alongside them. The full suite was not repeated after this isolated test correction.
- Earlier focused story/task/calendar regression run: 13 passed.
- The live loopback API was exercised with separate organizer/player accounts:
  create, publish, join, validate, repeat submission without extra coins, and
  joined/started/finished counts all passed.
- Rendered RU phone screenshots of the cabinet and editor were inspected. RU/EN
  preview widgets were tested. These are developer checks, not participant testing.
- Dart formatting and `git diff --check`: clean.
- Server-connected release web build: succeeded with
  `--dart-define=ANFILADA_SERVER=http://127.0.0.1:8001`. The existing CupertinoIcons
  font-family warning remains; the cabinet uses MaterialIcons and its screenshots
  were inspected. The preview serves the updated build on port 8100.

## What a reviewer should look at closely

- Role grants use account UUIDs rather than unverified emails. Every private
  operation checks ownership; invitations grant participation, never editing.
- Published catalogues and task order are immutable. The server checks prerequisites
  at authoring time and task order/answers at submission time. Task assets remain
  shipped with the app, so deploy client/server together when changing asset support.
- Task rewards are shared with ordinary adventures: using an already completed task
  in another custom quest does not grant another first-completion reward. No extra
  custom-quest completion reward is added.
- Custom quest events have their own account-partitioned device outbox and sync from
  the hub. Failed/rejected events stay pending. The existing 31-day event age limit
  remains. Download before entering the museum; task play makes no network requests.
- Started means at least one validated task, not just opening the quest. Results are
  aggregate counts per release; no individual child identifiers are exposed.

## Not done / follow-ups

- No custom question authoring, uploads, invitation revocation, public catalogue,
  guest enrollment or individual student dashboard. The editor can assemble only
  existing catalogue tasks, as agreed for the first version.
- No physical devices, participant testing, production deployment or GitHub CI run.
  Existing content verification warnings remain visible in task play.
- The isolated local fixture uses existing test mode on loopback, without the
  Redis-dependent auth rate limiter. Dev/prod behavior is unchanged and needs Redis.
- The full Flutter test log is in ignored `app/build/organizer-final-tests.log`;
  final focused checks and demo helpers are local developer artifacts.

## Suggested review order

1. Backend schema/migration, service, API, authorization and regression tests.
2. Flutter editor/player, persistence, translations, UI tests and walkthrough.

## Button spacing follow-up

At the user's request, `app/lib/features/organizer/organizer_screen.dart` now uses
the existing spacing tokens: 8px between neighboring actions and 16px before the
editor action group and task continuation. The invitation form and organizer
actions also have separate spacing. No shared theme or backend behavior changed.

The six organizer tests passed again and the analyzer stayed clean. The offline
resume test now scrolls until the lazily built Next button is present before
checking that it can be tapped; persistence assertions remain unchanged. Refreshed
cabinet/editor phone screenshots were inspected. No new test was added for this
layout-only change; backend checks were not repeated.

The profile entry was subsequently changed to the same `AppCard`/`ListTile`
presentation as My discoveries and Vasily's room, with a bilingual description and
16px separation. The 12 RU/EN responsive profile checks passed, the analyzer stayed
clean, and a refreshed phone screenshot was inspected. Only the profile widget and
both ARB files changed; no backend behavior or shared design component was changed.
