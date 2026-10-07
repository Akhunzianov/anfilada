# 0010 — Museum location duels

Date: 2026-10-07
Status: accepted for the draft demo

## Context

The demo needs a spatial activity alongside courses, quizzes, missions and the
artist studio. The player recognises a real interior and locates it on the existing
second-floor plan. The first catalogue spans six visually distinct rooms across
the museum, rather than pretending they all belong to the Dutch painting route.

## Decision

- Add `variant: territory` to the existing live battle API; classic is the default.
  No new service, table, migration, dependency or transport is required. The existing
  course foreign key groups the match under Hermitage; this is a museum-wide game,
  not a new learning course or a claim that the player visited these rooms.
- Draw all six locations once, then three distinct locations again for recapture.
  Each round lasts the existing configured server round duration (15 seconds by
  default). The first correct answer received before the deadline captures the room.
  Compare server timestamps, not rounded speed bonuses. An exact tie or two wrong
  answers preserves ownership. The final score counts held rooms, so a recapture
  can decrease the opponent's score. The existing duel ledger awards participation
  and a win once at the end.
- Store question data in the existing JSON snapshot. Answers, explanations and
  capture results stay hidden until resolution. Derive ownership by replaying
  resolved rounds in index order. Repeated resolution cannot award extra rooms.
  Live results carry the complete ownership map; reconnecting restores it from DB.
- Offline training uses the same capture rule and a monotonic clock. Vasily's
  guesses/times are drawn when the match starts. Training has no server reward,
  balance write, visit event or outbox event. Leaving disposes its temporary match.
- Author location metadata and image credits in YAML, validate with JSON Schema,
  and export into the existing app bundle. Source/author/licence remain visible in
  the reveal and scouting gallery. Location and plan verification remain explicitly
  pending human review. No invented dates, architects or exhibit attributions.

## Content decision

The user explicitly authorised including the six selected openly licensed Commons
photographs in the public draft repository on 2026-10-07. The files are bundled as
Commons-sized previews with original framing, source/author/licence/resize notices
and integrity hashes recorded under `content/territory/`. All six were visually
inspected; RU/EN explanations describe visible differences rather than invented
historical facts. The map and content retain their human-verification flags.

Official Hermitage panoramas are explicit external links after the reveal or while
scouting; their room titles would disclose an answer during play. The web build
opens a new tab with `noopener,noreferrer`; other platforms copy the direct link,
without adding a URL-launcher dependency. No official panorama tiles or viewer
scripts are redistributed. Research and source links are documented separately.

## Consequences and limits

- Live play uses the existing single-process room runner and requires a server.
  This change does not add a multi-worker coordinator.
- Offline assets necessarily allow a determined player to learn locations in
  advance. Recognition is the point; there is no new anti-cheat or telemetry.
- The floor plan and coordinates remain unverified. This is a game map and does
  not promise an accessible, open or physically navigable museum route.
- The round uses an interior photograph, not an embedded 360-degree view. A future
  spherical-photo mode needs appropriately licensed panoramas and its own viewer.
- Training progress is temporary; leaving resets the current match.

## Shared integration for review

Minimal additions to API client and battle DTOs/reducer, bundle reader/exporter,
router, Home/Battles entries, RU/EN ARB, content schema/validator and content CI.
No changes to auth, review storage, studio storage, museum check-in or ledger rules.
