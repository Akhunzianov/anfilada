# Pixel adventure map

The second pixel slice replaces the illustrated adventure-selection cover with a
full-screen scrollable level path. Museum and location still select the same authored
story and its existing saved checkpoint. No content or economy values changed.

## Navigation

- The next unfinished level is playable; later levels are disabled.
- Checked levels open a separate read-only `/solutions/<location>/<number>` page.
- Play opens the current task. After solving, Next task saves the next checkpoint and
  opens the following task directly. Adventure in the fixed footer opens the map. End-of-chapter narration/discoveries remain available.
- Continue from pause/profile returns to the map. A fixed Play level action is also
  available, so the next action stays visible on a long phone map.
- For later levels, the map scrolls once to the next/current level. Manual scrolling
  remains free; switching theme does not reset scroll focus.
- First entry offers Vasily’s introduction, then opens the first actual task.

## State and rewards

`StoryAdventure.checkpointForLevel` only admits the current level. Reopening that
level preserves attempts and puzzle state. Entering the next level after a completed
one clears that task's local attempts/puzzle and keeps the drawing. The controller
writes through the existing store and its owner-change/save-failure guards.

Level states are derived from real checkpoints, not a second completion list. The
solution route checks that a level is completed, including for manually entered URLs.
It never calls a progress writer, reward service or outbox recorder. The real story
player retains the existing quest-reward pipeline. Museum play remains offline.

Solutions display sourced answers/discoveries, highlight a spot target, show matching
fragment pairs, show the reconstructed image, list ordered clues or show saved ink as
appropriate. Museum content keeps its existing unverified-content notice.

## Checks

Coverage includes a full museum chapter on phone and notebook, the full home chapter,
locked/current/completed rules, preserving partial attempts, reviewing each existing
solution type, blocking direct solution URLs for unfinished levels, unchanged outbox
and checkpoint during review, and six responsive widths with 150% text in both locales.

The original `/pixel-lab` style sample remains available with the PIXEL_TRIAL build
flag. The normal app now uses the pixel map in its normal flow. Full foreground
Vasily’s introduction and optional help are implemented. Solved tasks show inline
discoveries and Next task, with no automatic dialogue or detour through the map.
Additional task mechanics remain a later slice.

## Additional interactive chapters

Museum now has seven levels; home has nine. Each ends with three new practice
puzzles before its closing narration: a four-piece picture mosaic (tap to swap or
long-press to drag), reorderable story notes (drag or use arrows), and a repeat-the-
symbols memory code with no timer and an optional second look. Content and solutions
live in the bilingual story document. Existing painting references retain their
credits; these puzzles add no museum facts or quest rewards. Solved levels expose
read-only pictures, note ordering and symbol sequences.

Version two retains the existing task prefix. Its explicit previous-ending index
keeps partial earlier tasks untouched and resumes completed version-one stories
at the first new puzzle, preserving drawings and the old stored checkpoint.
