# Application button spacing — local review

Date: 2026-11-26. Branch: `slice/2-rewards-and-vasily`.

## What I changed

Used the existing `AppSpacing.sm` (8px) for missing action gaps and wrapped-row gaps.
Existing larger section spacing is retained. The changes are layout-only: callbacks,
navigation targets, progression, rewards, strings and shared theme remain unchanged.

| Files under `app/lib/features/` | Change |
| --- | --- |
| `story/presentation/adventure_selection.dart` | Space optional Home/Museum actions independently, including quick play, daily tasks, new cases and visit resume. |
| `story/presentation/story_screens.dart` | Separate Profile and Change location in the story ending. |
| `story/presentation/story_tasks.dart` | Give drawing actions vertical space when they wrap. |
| `profile/account_actions.dart` | Space account actions in their column. |
| `expeditions/case_choices.dart` | Separate the lead choices from Cancel. |
| `expeditions/planner_screen.dart` | Separate Back from the room/duration/build actions. |
| `expeditions/museum_guidance.dart` | Separate arrival from room help and space wrapped help actions. |
| `expeditions/postcards.dart` | Separate visit resume, recall, map and postcard-library actions. |
| `expeditions/postcard_personalisation.dart` | Space wrapped postcard actions and stamp choices. |
| `expeditions/expedition_tasks.dart` | Space rows of palette choices. |
| `expeditions/new_puzzles.dart` | Space precision-control arrows on both axes. |
| `battles/territory/panorama/panorama_screen.dart` | Separate Play/Explore and space wrapped room choices. |
| `battles/territory/panorama/panorama_surface.dart` | Space wrapped panorama controls on both axes. |
| `quests/photo_screen.dart` | Space camera/gallery actions when they wrap. |
| `review/copy_screen.dart` | Separate Undo and Evaluate. |
| `review/review_screen.dart` | Separate Retry and Next in the failed-save state. |
| `studio/presentation/studio_controls.dart` | Space wrapped object/layer/edit/background/frame controls. |
| `studio/presentation/studio_gallery.dart` | Space wrapped artwork actions. |
| `studio/presentation/studio_screen.dart` | Space wrapped palette and workshop-tab rows. |
| `visit/map_screen.dart` | Space physical/virtual visit actions when they wrap. |

## Out-of-slice edits

The user explicitly requested an application-wide pass. The table lists all changed
app files: story/navigation presentation (slice 1), profile (slice 2), visit UI
(slice 3), activity/review UI (slice 4), battle/panorama UI (slice 5), and the related
adventure/studio/quest presentation. No backend, content, dependency or shared
component API was changed. This report is the only documentation change.

## Review method

Searched button constructions across `app/lib/features` and `app/lib/design`, then
used the already installed Dart analyzer to inspect adjacent action groups, conditional
actions, repeated choices and `Wrap` spacing. Reviewed the matches in their parent
widgets instead of applying a global padding rule.

The remaining audit matches are deliberate false positives: mutually exclusive
branches in difference puzzles/duels/shop, battle answer loops already containing
8px gaps, and mission children spaced by `MissionPage` with 16px gaps. Dialog action
bars, navigation bars, segmented controls and puzzle grids retain their own layouts.
The audit/export helpers and logs live under ignored `app/build/` and introduce no
project dependency or new CI requirement.

## Verification

- Full `flutter test --concurrency=2 --reporter expanded`: **311 passed**.
  Log: ignored `app/build/button-spacing-tests.log`.
- `flutter analyze`: no issues.
- Dart formatting and `git diff --check`: clean.
- Developer screenshot export: passed. Inspected the refreshed Home adventure map,
  Museum planner and account-action group on a 390px phone; the adjacent controls
  are visibly separated. Existing RU/EN layout coverage also passed in the full run.
- Release web build with the local API address: succeeded. The updated preview is
  served on `http://127.0.0.1:8100/`.
- No new tests were added for the layout-only changes. Existing tests exercise
  RU/EN phone/tablet layouts, enlarged text and the affected interactive flows.
- Backend checks were not repeated; no backend code changed.

## What a reviewer should look at closely

Home adventure buttons appear conditionally; gaps must follow the visible actions
rather than leaving a series of empty spacers. Wrapped action groups need both
horizontal and vertical spacing on a phone. All navigation callbacks are retained.

## Not done / follow-ups

This is developer inspection and automated layout verification, not participant or
physical-device testing. The existing CupertinoIcons build warning is unrelated to
these layout changes. No GitHub push, deployment or CI run is part of this task.

## Suggested review order

1. Home/Museum adventure action groups, visit planner and ending.
2. Profile and activity action spacing; wrapped controls on narrow screens.
