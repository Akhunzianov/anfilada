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
