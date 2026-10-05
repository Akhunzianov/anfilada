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
