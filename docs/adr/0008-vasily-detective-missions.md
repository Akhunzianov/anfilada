# ADR 0008 — Vasily's detective missions

- Status: accepted for the university demo
- Date: 2026-10-05

We want a playful demo for children instead of a sequence of art-history
tests, so the first mission is a short detective adventure. The first mission combines finding
a detail by tapping a reproduction, rebuilding its shuffled strips and observing a
musical scene. Three collected symbols open a fictional secret box.

Missions are authored in bilingual `content/missions/*.yaml`, validated by
`mission.schema.json` and exported into the existing app content bundle. Steps
reference existing quest IDs and pictures; the adventure does not add another type
to the four review exercises. Narrative text is explicitly fictional. Observations
are derived from the bundled images, with their source URLs retained in the data.
Existing artwork captions and hall references remain unverified where the original
course is unverified; this feature does not certify them.

The mission has no timer, limited lives or negative rewards. Wrong attempts offer
another try and hints. Image-area selection and strip arrow buttons provide an
alternative to precise tapping and dragging. Museum mode displays the course's
hall reference, with its existing unverified warning, but is not a check-in.

Drift schema version 2 adds `mission_memories` keyed by account and mission ID.
Version 3 separates the earned trophy from the current run's completion. Migration
preserves trophies from completed version-2 missions without granting unfinished
missions a trophy. Replay starts from the first clue and never removes the earned
seal. A separate album route stays available while a new run is in progress.
Checkpoints, discovered clues and the final trophy are local to the device/browser
origin. Migration from version 1 preserves the review table. Each transition waits
for a local save; a failed write keeps the previous checkpoint for retry. The album
uses the saved completion flag, so the trophy survives restarting the app.

Missions do not submit existing quest completions, mutate the visit outbox, or award
XP/coins. A later server reward/sync design needs its own idempotent event contract;
local fictional trophies do not claim server-authoritative progression.

No new dependency or hosted service is introduced. Shared changes are limited to
the bundle reader/exporter, home entry, route additions, SQLite table/migration,
localisation and content validation CI. The branch continues the pending review PR;
existing PRs do not need to be merged before testing it.

The second adventure, Vasily's night gallery, adds a mission-only memory task:
three, four and six pairs of cropped painting fragments. Crop rectangles are
normalised content data, validated for positive dimensions and uniqueness. Each
board shuffles on creation, hides pair identities and retains matching cards.
Wrong pairs wait for an explicit retry, without timers or penalties. Rendering
preserves the original image proportions and uses bundled assets only.

Each mission authors its own bilingual trophy title; progress remains keyed by
mission ID. No storage migration is needed. During a write, the previous state
stays visible; failed writes keep the solved board available for retry. A stable
error-message slot prevents inserting feedback from recreating the task widget.

Partial boards, strip arrangement, wrong attempts, selected location mode and
unfinished lock input are temporary; saved clues and completed steps resume after
leaving or restarting. Reopening an unfinished memory round creates a new board;
completed rounds and earned trophies are preserved.
