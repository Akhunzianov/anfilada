# Expressive story design

## Screen hierarchy

The opening contains only two main choices: At the museum and At home, with generated
matching illustrations. Museum names and story selection belong on the next page.
Brand, language and appearance controls remain in the shared header.

Choosing a location opens a full-screen Your adventure route. An illustrated cover
and a short finite fade/zoom introduce the page; museum selection, the selected story,
its saved road and Start adventure follow. Reduced-motion settings disable animation.
Only Hermitage content currently ships. Starting/resuming uses the existing per-owner,
per-museum story checkpoints and offline content.

Light and dark themes are selected from the sun/moon Appearance menu. The device
preference is saved and applied by MaterialApp to opening, selection, story, pause,
profile and supporting screens. Images retain their original colors. Theme changes
never alter progress or rewards.

On the pause page the title appears above a row: explanatory text on the left, a
larger Vasily on the right. Profile keeps its large equipped companion, wardrobe,
real balances and one fixed Continue action. Quizzes retain distinct bordered answer
buttons with explicit wrong-answer feedback.

Generated assets and exact prompts are recorded in
`app/assets/illustrations/PROVENANCE.md`. The gallery cover is fictional decoration.

## References and interpretation

- [Material 3 Expressive research](https://design.google/library/expressive-material-design-google-research):
  use color, shape and scale to make the next action stand out.
- [Duolingo's learning path](https://blog.duolingo.com/new-duolingo-home-screen-design/):
  combine varied activities into one guided progression rather than separate menus.
- [Finch](https://finchcare.com/): keep the companion visible and welcoming.

These are design references, not evidence that our app has been validated with
children. Family usability sessions and a physical museum visit remain necessary.

## Road behavior

The road sits directly on the page on wide screens and becomes a horizontal trail
on phones. Desktop captions sit beside the route so connecting lines never cross
them. Waypoints are circular, with the current level highlighted and solved levels checked.
Nodes correspond to actual tasks, excluding the introduction and ending. A solved
task is checked immediately; the following task becomes current. Future tasks are
locked. The road does not introduce skipping or another mode-selection menu.
Saved checkpoints drive the road, so it survives a restart. Reduced-motion settings
disable its brief transitions.

## Adding another museum

Each document in `content/stories/adventures.json` declares a unique `id`,
`museum_id`, bilingual `museum_name`, positive `version`, `course_slug`, location
and steps. Supply both museum and home stories for each museum, its course and
quests, and its panorama collection under `content/panoramas/<museum_id>.json`.
Museum stories declare `starting_hall`; home stories declare `panorama_room`.
Panorama steps carry a bilingual offline fallback.

The opening shows a museum selector only when more than one museum exists.
Story selection and panorama lookup use museum metadata. Saved progress is isolated
by owner, museum, story ID and version. Keep a version for compatible copy changes;
increment it when changed step identities/order make old checkpoints incompatible.
Existing version-one Hermitage checkpoints are read from the previous storage key.

Run content validation and `tools/export_app_content.py` after authoring. Validation
checks IDs, versions, language pairs, museum/course/quest references and panorama
rooms. Only the Hermitage currently ships; future museums still need authored,
verified content. Standalone legacy activities remain Hermitage-specific until
separately adapted.

## Verification

Flutter analysis passed and all 188 Flutter tests passed, including full museum
flows on phone and notebook, home activities, persistence and live road states.
Twelve layout cases check both languages at widths 320, 768, 920, 948, 1024 and 1440 with
150% text, including illustration/text separation and an untruncated profile title.
The release web build succeeded. No backend schema or economy changes were needed.
