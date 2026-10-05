# Development log

## 2026-10-05 — Offline practice battles and quiz image fix

Branch: `slice/5-demo-battle-polish`. The user authorised continued development
across slices while teammates are not working on the repository.

### Behaviour

- Battles now offers **Challenge Vasily**, an offline computer opponent. Choose a
  course, play up to five shuffled questions with 20 seconds per question, compare
  accuracy and speed scores, and review every answer after the match.
- Questions reuse bundled year exercises and anywhere quests. Hall-only quests
  stay in the museum visit flow. No new museum facts or dependencies were added.
- Timeouts award zero points; feedback pauses the clock until Next. Repeated taps
  cannot submit a round twice. Leaving the screen disposes its timer.
- Practice points stay inside the match: profile XP, coins and sync outbox are
  untouched. Existing server battles and ledger rewards keep their behaviour.
- Enlarging a quiz painting now respects `showCaption: false`, preventing the
  caption from revealing the year. Gallery pictures retain captions and credits.
- New interface strings are available in Russian and English.

### Changed files and review focus

- New `app/lib/features/battles/practice_{battle,providers,screen}.dart`: question
  selection, scoring, timer and interface. Review the local-only reward boundary.
- `app/lib/features/battles/battles_screen.dart`: practice entry point.
- Shared files `app/lib/core/router.dart`, `app/lib/design/widgets.dart` and both
  `app/lib/l10n/*.arb`: one route, caption forwarding and translations. These are
  the small cross-slice changes needed by the feature.
- New tests `practice_battle_test.dart`, `practice_screen_test.dart` and
  `picture_viewer_test.dart`: scoring, timeout, round progression, offline match,
  unchanged rewards and caption regression. The caption test failed before the fix.
- `docs/demo-script.md`: reproducible demonstration path.

### Validation

- Backend: 69 tests passed; Ruff lint/format and mypy passed.
- Flutter: 63 tests passed; `flutter analyze` passed.
- Release web build succeeded; manual browser check covered choosing a course,
  a timed question and scored feedback. It also verified that answer buttons are
  individually accessible after excluding the decorative timer bar from semantics.
- Content validation: 0 errors, 41 pre-existing warnings; generated content is current.

### Limits

- Content remains unverified, visibly labelled in the round. Existing content
  warnings are not resolved by this change.
- Practice matches are temporary; leaving the screen ends the match. They do not
  need a server and do not claim to be online multiplayer.
- Native Android/iOS builds and physical-device checks were not performed.
- Commits stay in the draft repository; nothing is pushed or copied to the graded repo.

## 2026-10-05 — Live battle reconnection and server deadline

### Behaviour

- Reconnecting during an open round now restores its question, remaining time and
  whether the player already submitted an answer. The snapshot excludes answers
  and opponent submissions. It is sent only to the connecting player.
- The client keeps the submitted state from that snapshot. During a lost connection
  answer buttons are disabled; Try again opens a fresh connection to the same match.
- The server rejects answers at or after the round deadline, even if its timer task
  has not yet resolved the round. Such answers cannot change scores or ledger rewards.
- The decorative live timer bar no longer hides answer buttons from accessibility.

### Files and validation

- Slice 5: `backend/src/anfilada/services/{battle,battle_live}.py`,
  `backend/tests/test_battles_live.py`, `app/lib/features/battles/{battle_providers,battle_screen}.dart`,
  `app/test/battle_test.dart` and new `app/test/live_battle_screen_test.dart`.
- Four new backend cases and the client message test failed before the fixes.
  Backend: 73 tests passed. Flutter: 65 tests passed, including a widget check that
  answers are disabled offline and enabled after retry recreates the connection.
- Ruff lint and format, mypy and Flutter analysis passed. Release web build succeeded.

### Review limits

- Reconnection snapshots use deterministic service tests; the existing WebSocket
  integration tests still cover timed rounds, results, authentication and rewards.
- A physical two-device disconnect/reconnect was not tested. Rooms still require
  one backend process, as documented by the existing implementation.
- A reconnect between rounds waits for the next question; the finished match is
  restored through the existing state message.

## 2026-10-05 — Durable spaced review

Branch: `slice/4-spaced-review`, based on `slice/5-demo-battle-polish` (PR #1).
The user approved Drift/SQLite dependencies and requested finishing this slice,
opening its PR and then pausing further development.

### Behaviour

- The review plan shows due cards, collection size and next review time. Due sessions
  use intervals of 1, 3, 7, 14 and 30 days; mistakes return in 10 minutes and within
  the current session. Extra practice leaves the saved schedule unchanged.
- SQLite preserves both unlocked card IDs and review intervals through app/browser
  restarts. Cached cards use bundled bilingual content and remain available even if
  the existing server visit request hangs or fails.
- An answer is saved before Next becomes available. A failed write offers Retry;
  repeated submissions cannot advance a future card several times.
- Each account has its own local history. Token refresh keeps the same identity;
  changing accounts resets the current session. No client reward calculation or
  ledger/outbox mutation was added.
- Russian and English interface strings, loading/empty/error/retry states and a
  font-independent completion icon are included.

### Files and review focus

- Slice 4: `app/lib/features/review/{review_schedule,review_store,review_providers,review_screen}.dart`
  and review tests. Review the due boundary and the difference between scheduled
  study, immediate relearning and optional practice.
- Shared storage: new `app/lib/core/storage/{database,providers}.dart`; shared auth:
  `app/lib/core/session.dart` exposes the JWT subject only as a local partition key.
  It does not perform or replace server authentication.
- Shared localisation ARBs, `app/pubspec.yaml`/lock, `app/build.yaml`, test fixtures,
  `.github/workflows/app.yml` and README: dependencies, generation and setup. These
  cross-slice edits are necessary for the approved SQLite feature.
- Web: the official Drift 2.35.1 worker, SQLite WASM, MIT notice and source/checksum
  record in `app/web/drift-assets.md`.
- ADR 0007 records the rules and storage boundary. The demo script includes a
  restart/review walkthrough.

### Validation

- 84 Flutter tests passed: 19 new tests cover interval progression, UTC timestamps,
  real SQLite reopening, account isolation, repeated submissions, offline collection,
  due filtering, unchanged practice rewards, save/retry, account switching, full
  screen flow, automatic due refresh and loading/empty/error states.
- `flutter analyze` passed; the complete CI Dart format check passed.
- Drift generation succeeded; generated `.g.dart` files remain ignored and CI now
  generates them explicitly. Release web build and WASM dry run succeeded.
- Manual browser check: virtual hall visit, two correct review answers, next-day
  schedule and preserved collection/schedule after page reload. The final icon
  correction was rebuilt and covered by the screen tests.
- Backend/content files were not changed in this slice. Their previous checks were
  73 backend tests and content validation with 0 errors, 41 existing warnings.

### Limits

- Learning history is local to the device/browser origin; no cloud sync is claimed.
- Existing demo visits/XP remain in memory; the persisted review collection is
  deliberately independent of their counters after a restart.
- First-time server visit import still uses the existing course request. Cached or
  pending cards do not wait for it. No museum facts were added or reverified.
- Native Windows SQLite was tested, but Android/iOS release builds and real devices
  were not tested. Use the current Flutter stable SDK documented in README.
