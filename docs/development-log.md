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

## 2026-10-05 — Vasily's detective mission

Branch: `slice/4-vasily-detective-mission`, based on `slice/4-spaced-review` (PR #2).
The user approved a playful museum detective adventure instead of continuing with
more date questions. Pending PRs remain unmerged for the captain to integrate later.

### Behaviour

- Home has a direct entry to Vasily's missions. The missing seal case has an intro,
  three connected clues, a final symbolic combination and a persistent album trophy.
- The player taps a glove on a portrait, restores three shuffled image strips with
  arrow controls, then identifies the musician's instrument. A wrong attempt does
  not cost lives or reward points. Hints and an alternative 3×3 area selector help.
- The fictional note uses the discovered objects to open a secret box. The final
  reveal makes the boundary between Vasily's game and museum history explicit.
- Home/museum modes explain how to play; museum mode displays the bundled hall
  reference and its unverified warning. It does not register a physical visit.
- Steps save locally before continuing. SQLite checkpoints and the completed trophy
  survive restart and are isolated by account. A save failure leaves the previous
  checkpoint available; a read failure offers Retry.
- No XP, currency, existing quest completion or visit outbox write is introduced.
  Both languages and all artwork assets ship with the app for offline play.

### Files and review focus

- New slice-4 mission models, providers, store and widgets in
  `app/lib/features/missions/`, with two test files.
- Content is data in `content/missions/vasily-seal.yaml`, with a new JSON schema.
  Image observations were checked against the bundled reproductions; existing
  source URLs are recorded. Original captions/facts are not re-certified.
- Minimal shared/cross-slice edits: home entry, router additions, bundle reader and
  exporter, generated `app/assets/content.json`, localisation ARBs, content validator
  and CI. No dependencies or additional hosted services were added.
- Storage schema version 2 adds only the mission table; review data is preserved.
  Review migration, per-account progress and the difference between local trophies
  and server rewards when transferring this work into the graded repository.
- ADR 0008 and the demo script describe the gameplay, storage boundary and walkthrough.

### Validation

- 96 Flutter tests passed, including 12 new tests for the complete adventure, wrong
  answers/combination, duplicate and skipped transitions, loading/read retry,
  write failure/retry, account changes, narrow screen with 1.6× text, unknown mission,
  return from the album's root route to Home,
  SQLite reopening and migration from the previous schema without losing review data.
- New storage/target tests were first run before feature files existed and failed.
  The complete widget scenario verifies image interactions and the actual persisted
  completion state after reloading its provider.
- Three Python content tests passed: valid mission, missing translation/duplicate
  combination, unresolved picture reference/inverted hotspot. Ruff checks and format
  passed; bundle export check passed; content validation: 0 errors, 41 existing warnings.
- Flutter analysis passed; complete Dart format check found no changes. Release web
  build and WASM dry run passed. A final navigation adjustment keeps Home reachable
  from the album screen after the mission ends.
- Manual release browser run without backend: all three tasks and the lock completed;
  a clue persisted after page reload. Strip crops and the final seal were visually
  inspected. Final follow-up adds hall references and unverified-content labels.

### Limits

- One authored mission. Checkpoints/trophy are local to the current browser origin
  or device, without cloud sync or server rewards. Partial strip order, hints and
  unfinished combination input reset when the screen is recreated.
- There is no replay button yet; use a fresh browser profile/origin for a fresh-start
  demo. Existing artwork captions and hall locations remain marked unverified.
- Native Android/iOS builds and real museum/device checks were not performed.
- Backend runtime code was untouched; its full suite was not rerun for this feature.

## 2026-10-05 — Replay without losing the detective seal

Branch: `slice/4-mission-replay`, based on the pending detective mission PR #3.

- Play again is available from a completed mission and its album page. It starts a
  new checkpoint at the first clue and preserves the already-earned seal.
- The album has its own route and remains accessible during another investigation.
  Opening that page does not mark the current run as complete.
- A direct/replayed mission always has a Back button to the mission list; the album
  remains reachable there, and its list has a Home return button.
- SQLite version 3 adds a separate trophy flag. Completed version-2 missions retain
  their seal after migration; unfinished ones do not gain one. The version-1 review
  migration still works. Trophy writes are monotonic within a transaction.
- A failed restart write keeps the finished checkpoint and offers another attempt.
  No XP, coins, quest completion or visit outbox mutation is introduced.
- Minimal shared edits: database migration, one album route and RU/EN replay text.
  No new dependency, service, backend code or factual museum content is added.
- All 100 Flutter tests passed, including four new tests covering replay persistence,
  failed restart, album navigation during another run and migration from version 2.
  The reopening test also verifies a replay checkpoint and retained trophy. The
  replay test failed before implementation because the API/flag did not exist.
- Flutter analysis and the whole Dart format check passed; release web build and
  WASM dry run passed. Demo instructions and ADR 0008 now describe repeatable runs.
- Manual browser check on the previous version-2 saved mission: its earned seal
  migrated, Play again returned to the first clue with an empty notebook. The
  final build also returned to the mission list and opened the retained album
  during the new run. The same path is covered by the router widget test.
- Progress remains local to the device/browser origin; Android/iOS and real devices
  were not checked. Previously pending PRs are left for the captain to merge.

## 2026-10-06 — Vasily's night gallery, a second offline mission

Branch: `slice/4-memory-mission`, based on the pending replay PR #4.

- Added a bilingual fictional night adventure with three memory rounds: three,
  four and six pairs of painting fragments. Cards shuffle on creation; matching
  cards stay open. A wrong pair waits for an explicit retry, without timers,
  penalties or lives. A card cannot match itself.
- Crop rectangles come from mission YAML and retain the original image aspect
  ratio. No new image download is needed: the paintings already ship in the app.
  Closed cards do not render their artwork or expose pair identity in accessible
  labels. Each card reports its number and hidden/open/matched state and exposes
  a tap action only while it can be opened.
- Moon, paw and star clues open the final box in moon → star → paw order. The
  Night gallery star has its own album title; the first mission retains its seal.
  Progress uses the existing account/mission storage, with no database migration.
- Fixed a failed-write regression: a loading state or insertion of the error
  message recreated the board and lost found pairs. The previous state now stays
  visible while saving, and feedback has a stable slot. Retry retains the solved
  board. The integrated regression test failed before this fix and passed after it.
- Minimal shared edits: RU/EN strings, exported content bundle, mission schema,
  validator and content tests. The first mission gains a trophy title in YAML;
  its gameplay is unchanged. No dependencies, services, backend, rewards, ordinary
  quest completions, visit events or review schedule changes.
- All 104 Flutter tests passed, including four new tests for both mission
  definitions/translations, full gameplay with a failed save, persisted completion
  and independent trophies, narrow screen with 1.6× text, hidden artwork,
  self-pair rejection, wrong-pair retry and accessible tap actions.
- Five Python content tests passed, including required, unique and positive crop
  validation; Ruff checks/format passed. Content validation: 0 errors, 41 existing
  warnings. Bundle freshness passed. Flutter analysis and whole Dart format passed.
- Browser release build and WASM dry run passed. The manual browser check inspected
  closed cards and an opened portrait fragment without a backend. ADR 0008 and
  the demo script describe the mechanic and its persistence boundary.
- Completed rounds and earned trophies persist; unfinished card arrangements reset
  and shuffle when reopened. Progress remains local to this device/browser origin.
  Existing hall/caption data remains unverified; no new factual museum claims are
  introduced. Android/iOS, real devices and the backend suite were not checked.
- Existing PRs remain for the captain to merge. Stop after this PR and wait for
  another user instruction before starting a new task.

## 2026-10-06 — Artist’s studio and personal exhibition

Branch: `slice/4-artist-studio`, based on the pending second-mission PR #5.

- Added a complete offline creative activity from Home: ten illustrated objects,
  direct dragging, precise arrows, scale/rotation/pigment, duplicate, remove and
  layer ordering. Three authored starting scenes and a blank scene are available;
  undo returns the previous composition when a new scene is selected.
- The shared renderer draws directional shadows, window/arch background, reflected
  light, cloth folds, flowers, candle glow, grain and a frame. Five six-colour
  palettes, light direction/intensity/warmth, cloth and frame controls change the
  entire painting. Freehand brush supports pigment/width and undo/clear strokes.
  Clean fullscreen viewing and 1600×1200 PNG rendering reuse the same painter.
- Three bilingual creative briefs have live composition checklists without marks,
  timers or negative rewards. Inspiration opens two already-bundled paintings;
  existing captions remain marked unverified. YAML/schema validation and bundle
  freshness checks cover all added authored material. No new factual claims.
- Added owner-scoped Drift draft/gallery storage and schema version 4 migration.
  Review records and mission trophies survive migration/reopening. Gallery saves
  are independent snapshots; remix edits a draft, preserving the original. Delete
  asks for confirmation and has an undo action with account checks.
- Autosave serializes writes and retries without discarding work or undo history.
  Flush waits for newer edits made during a write. An account change cannot publish
  an old draft to a new gallery. Whole gestures create one undo step, with a bounded
  60-step history and keyboard undo/redo. Undo history is temporary; art is stored.
- Fixed a dialog lifecycle bug found by the complete widget scenario: disposing the
  title controller before the dialog finished closing caused a use-after-dispose.
  The dialog now owns its controller. Also separated gallery failure from draft
  save failure so a saved draft does not show a misleading autosave retry state.
- Twelve added Flutter tests cover codec bounds, gesture history, failed draft and
  gallery writes/retry, writes during editing, in-flight account switching, immutable
  snapshots, remix/delete/restore ownership, SQLite migration/reopening, complete
  editing/gallery UI, 360×800 layout at 1.6× text, and PNG decoding/resolution.
  The first model run failed before the model existed; the integrated UI test found
  the title-dialog bug before its fix. All 116 Flutter tests passed.
- All 73 backend tests and eight Python content tests passed. Flutter analyze,
  whole-app Dart formatting, Ruff checks/format with backend configuration, content
  validation (0 errors, 41 pre-existing warnings), bundle freshness and release
  web build/WASM dry run passed. Content CI now includes the studio tests.
- Manual release-browser check without a backend: added flowers, switched palette,
  named a painting, opened its gallery and reloaded; the saved composition remained.
  Wide canvas/toolbox layout and bilingual controls were inspected. PNG bytes and
  1600×1200 resolution are tested; the in-app browser did not expose a completed
  download event, so final file saving there is not claimed as manually verified.
- Shared/out-of-slice integration: home entry, router, bundle reader/exporter,
  schema-4 database table/migration, RU/EN localisation, content validator/CI and
  exported bundle. No new package/service, backend changes, rewards, battle events,
  review schedule or visit outbox mutations. Artwork pigments live in YAML; literal
  painter dimensions describe artwork geometry, while UI uses design tokens.
- ADR 0009 and demo-script.md document usage and boundaries. Browser-origin/device
  storage is local, without cross-device cloud sync; native PNG sharing is hidden
  and outside this change. Android/iOS and real-device performance were not tested.
  Reviewer focus: schema migration, save/account lifecycle and final mobile/demo
  feel. Existing PRs are left for the captain; stop after this PR.


## 2026-10-07 — Museum territory duel, implementation checkpoint

- Created `slice/5-museum-geoguessr` from integrated main `1238ea2`. Added a
  museum-wide recognition game with six locations, nine rounds, room capture and
  recapture, server-timestamp comparison, ownership scores and existing ledger
  rewards. Classic battle scoring remains unchanged. No new table or dependency.
- Added offline training against Vasily, a monotonic clock, selection on the
  zoomable plan or named chips, reveal, score animation, recap and replay. Added
  scouting, online room creation and Home/Battles/navigation integration.
- Added backend tests before implementation for capture, tie, invalid room,
  deadline and hidden answers; a two-WebSocket test plays all nine rounds and
  restores a finished match. Added Dart rule, clock/disposal, live reducer and
  narrow/wide widget scenarios.
- All 77 backend tests passed against real SQLite, plus backend Ruff and mypy.
  Ten Python content tests and all 124 Flutter tests passed; Flutter analyze was clean.
  After the full suite, a final credit-label change received another targeted UI check.
- The catalogue records six Wikimedia Commons source pages, authors and open
  licences. No new image files have been downloaded: explicit hosting approval
  requested under docs/agents/09-forbidden.md is still pending. Content validation
  correctly reports six missing images; visual explanations and browser/release
  verification remain unfinished. This is not a completed PR.
- Shared/out-of-slice additions: API client and DTOs, router, Home/Battles entry,
  bundle reader/exporter, RU/EN strings, content schema/validator and CI. Review
  ownership scoring and reconnect state carefully. ADR 0010 and territory-demo.md
  describe the remaining steps and the intended demonstration.


### Official panorama research follow-up

- Read the museum image-usage policy and the official Pano2VR viewer/configuration.
  Educational/student image use is listed, but no open redistribution licence for
  the entire tour or viewer was identified. The skin renders room titles, so a
  normal embedded tour would reveal the guessing answer.
- Confirmed official viewpoint IDs for all six catalogue rooms and recorded direct
  panorama/source links in YAML/schema and the exported metadata. No museum tiles
  or viewer code were downloaded into the repository. Five affected content/backend
  tests passed. Details are in territory-panorama-research.md.
- Automatic approval review rejected the attempted Commons-photo download: the
  tentative human response was not accepted as explicit rehosting authorisation.
  The operation did not run; no workaround was attempted. Waiting for a clear
  decision on adding those six licensed files to the public draft repository.

### Completion after explicit photo approval

- The user explicitly authorised bundling the six Commons photographs on
  2026-10-07. Downloaded only those six licensed previews, inspected each image,
  and recorded authors, source pages, licences, resize notices and SHA-256 hashes
  in content/territory/README.md. Added distinct visual explanations in RU/EN.
  The prior missing-asset and approval blockers are resolved.
- Official panorama buttons open an external tour on web and copy the direct
  URL on native platforms; guessing rounds do not expose these answer-revealing
  links. No museum panorama tiles or viewer code were copied.
- Final checks: 124 Flutter tests, 77 backend SQLite tests and 10 content tests
  passed. Flutter analyze, formatting of all 106 Dart files, backend/tools Ruff,
  backend mypy and bundle freshness passed. Content validation reports 0 errors,
  47 warnings (41 existing and six rooms awaiting human verification). Release
  web build and WASM dry run succeeded.
- Manually checked the release stub build without a backend at phone width and
  1280×900: navigation, actual photographs, selection, confirmation, correct
  capture, rival capture, ownership score and next-round state. Full nine-round
  server matches/reconnect/rewards are covered by two-WebSocket integration tests;
  a two-browser manual online match and native builds were not exercised.
  The in-app browser did not expose a new tab after the external panorama click,
  so external-tab navigation is not claimed as manually verified there.
- Shared/out-of-slice integration is additive: core API client/stub/DTOs/bundle
  reader/router, Home/Battles entries, RU/EN strings, content exporter/schema/
  validator/CI and the existing fake API test signature. Review server-time
  capture rules, ownership restoration and snapshot/catalogue ordering closely.
- No new dependency, service, database model or migration. Offline training is
  temporary and awards no progression. The live runner remains single-process;
  this is a six-photo activity, not a 360-degree renderer. Keep room/map content
  marked unverified until human review. Stop after the PR; do not merge it.

## 2026-10-07 — Offline Hermitage 360° expedition

- Created `slice/5-panorama-geoguessr` on the still-open PR #8 branch. Added an
  offline, untimed single-player expedition with six shuffled interiors, map pins,
  one immutable answer per round, a final reveal, recap, replay and free exploration.
  New rounds/results reset scroll position and selection; a widget test exposed
  the stale-scroll issue before it was fixed. No progression or server writes.
- Built a Flutter GPU ray-projection shader for spherical images and six-face cube
  atlases, with drag/pinch/wheel, keyboard/arrows, zoom limits, reset and immersive
  view. Pixel-output tests verify turning/reset plus the cube ceiling and floor.
  Preloaded image/codec/shader resources are released when leaving the activity.
- The user authorised six official viewpoints for educational use, then clarified
  and authorised including prepared images in the private GitHub repository.
  GitHub's API confirmed private visibility; previous public-repo descriptions
  were incorrect. Bundled only six bounded-resolution atlases, about 4.9 MB,
  with official sources, copyright notice and SHA-256 provenance. This is not an
  open licence; public distribution needs a separate rights review.
- The opt-in Windows preparation script caches source tiles in ignored content/
  .cache, rate-limits sequential downloads, checks room IDs and packs face overlaps.
  Normal team use needs no ingest step or extra dependencies. CI never downloads
  museum images. Only prepared atlases, not the site/viewer/tile cache, are committed.
- Verification: all 134 Flutter tests passed; analyze clean; 115 Dart files passed
  formatting; 12 Python content tests passed; tools Ruff clean; bundle fresh;
  content validation 0 errors and 47 existing warnings; final release web build
  and WASM dry run succeeded. Backend is unchanged by this task (parent PR #8
  already passed SQLite/PostgreSQL CI); no new backend-test run is claimed here.
- Manual final release-browser QA without a backend: inspected all six authentic
  interiors, phone and 1280×900 layouts, drag, source starting angles, keyboard,
  wheel zoom, immersive view/close, correct pin/reveal and next-round reset.
  Automated narrow/wide scenarios complete all six rounds and replay. Real-device
  pinch, native builds and full performance profiling were not exercised.
- Shared/out-of-slice additions: router, bundled-content getter/exported metadata,
  shader/asset declarations, territory hub entry, RU/EN keys and content CI. Review
  cube orientation/seams, lifecycle disposal, final reveal/replay and image-use
  boundaries. No new package, service, model or migration. ADR 0011 and
  panorama-demo.md describe the demo and handoff. Stop after the PR; do not merge.

### 2026-11-17 — Pixel resources, companion greetings and readable profiles

- Branch: `slice/1-pixel-companion-polish`. The user selected a substantial demo
  improvement pass and explicitly approved the official Material/Cupertino packages.
- Added four original 16x16 resource sprites (XP, coins, trophies, streak flame) with
  shaded palettes and light/dark outlines. Existing shared counter/reward APIs and
  unknown-icon fallback are preserved. Editable source and a contact sheet are
  separate from the layout, with no external image service or extra graphics package.
- Added opt-in finite wave/purr/wink greetings in Profile, Play location and Vasily's
  room, with outfit preservation, keyboard/screen-reader support and reduced motion.
  Decorative task/export cats retain their prior behaviour. Greetings do not write
  events, advance stories, unlock discoveries or change XP/coins.
- Put the mobile wallet/level/today first; reveal longer goal explanations and task
  discovery/achievement details on demand. Pending sync and retry remain visible.
  Language controls and the existing adventure/wardrobe/collection routes remain.
- Migrated deprecated Flutter SDK design imports to the approved material_ui and
  cupertino_ui 1.0.0 packages. Kept the user's existing lockfile changes from their
  SDK update. Shared modern localisation delegates fix Russian test wrappers;
  explicit modern Material pages fix go_router 14's legacy app-type detection.
- CI pins Flutter 3.50.0, enforces the lockfile, and now also builds the release web
  target. No lint suppression, test skips or weakened assertions were introduced.
- Verification: 315 Flutter tests passed (32 new), analyzer clean, 227 Dart files
  formatted; 33 Python content tests passed in UTF-8 mode; exported bundle fresh;
  validator reports 0 errors and 104 existing editorial warnings. New RED checks
  caught missing resource art, reactions/disclosures and legacy route page selection.
  Widget tests exercise 320px/200% text, both locales/themes and greeting isolation.
- Shared/out-of-slice edits: mechanical app/test imports, app/router/localisation
  wiring, design primitives, profile/reward placements, RU/EN keys, dependency files,
  app workflow and SDK/docs. Backend, task content, reward rules, account storage
  and museum sources are unchanged. No new backend-test/PostgreSQL claim is made.
- Computer-use was stopped at the user's request; interactive browser QA was not
  completed. The artwork sheet was visually inspected. Native builds, physical
  devices and assistive-technology hardware were not exercised.
- ADR 0021 and pixel-companion-demo.md explain the implementation and review path.
  Stop after the PR and report; do not merge. Sync batching/rejections, actual
  PostgreSQL tests, account migration, leaderboards and security automation are
  separate follow-ups rather than unfinished pieces of this UI pass.
