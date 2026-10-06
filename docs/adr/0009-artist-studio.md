# ADR 0009 — Offline artist’s studio

- Status: accepted for the university demo
- Date: 2026-10-06

The studio extends the children’s demo with creative play: arrange a still life,
change illumination and colour, draw on the canvas, and keep a personal exhibition.
Three starting compositions and three optional creative briefs make the first
visit usable without a blank-canvas barrier. Briefs observe the composition rather
than grading art or awarding competitive points.

A dedicated feature owns document, catalog, creative rules, controller, storage,
renderer and screens. Ten vector objects are drawn by CustomPainter; this is the
Sprint-4 visual polish allowed by the project convention. Shadows follow the light
direction; gradients, cloth folds, reflections, grain and framing compose the final
image. The same renderer produces the canvas, previews, fullscreen view and PNG.
Selection handles are a separate overlay and never enter the exported painting.
No new packages, image generation, hosted services or runtime image downloads.

Palettes, presets and briefs are bilingual YAML in content/studio/atelier.yaml.
Schema validation checks translations, identifiers, bounds and references before
export into the bundled content. Museum inspiration reuses existing paintings;
their captions retain the existing unverified status. Creative prompts introduce
no factual museum claims.

Drift schema version 4 adds studio_pieces, keyed by owner and piece ID. The reserved
draft ID is excluded from the gallery. Migration preserves review records and
mission trophies; a real file migration/reopening test verifies this. Documents
are versioned JSON validated on read. A corrupt or unreadable draft displays a
retry state rather than silently resetting or overwriting work.

The editor keeps a bounded 60-step undo/redo history. A drag or slider gesture
creates one history entry. Changes autosave after 350 ms and navigation/export
waits for a write. Saves are serialized: edits made during an in-flight write are
persisted before flush completes. Failure retains art, history and dirty state
for retry. Account-generation checks keep an old write from updating a new
account’s screen or publishing old art into its gallery.

Saving to the gallery creates an independent snapshot. Remix changes the draft,
not the saved original. Deletion is confirmed and offers a short undo action;
restore checks the original owner. Draft and gallery persist on this device and
browser origin; undo history itself is temporary. This feature never changes XP,
coins, visits, battle results, review scheduling or the server outbox.

Web PNG export uses an offscreen 1600×1200 renderer and a browser download. Native
screens and local storage share the implementation, but native file sharing is
outside this change and its export button is hidden. Android/iOS and real-device
performance are not verified here. At most 24 objects, 80 strokes and 512 points
per stroke keep documents bounded; gallery storage has no artificial item cap.

Shared integration edits are limited to home/router registration, the content
bundle reader/exporter/validator/CI, RU/EN strings and the local database migration.
The branch is based on the pending second-mission PR; captain-owned merges remain
untouched. Upstream the content/model, database migration, controller/tests and
screens together so new routes cannot open against a missing schema or bundle.
