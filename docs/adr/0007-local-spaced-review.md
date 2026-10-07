# 0007 — Local spaced review

Status: accepted for the draft application, 2026-10-05. The user approved adding
Drift and SQLite dependencies before implementation.

## Context

Review previously repeated missed year cards within one in-memory session. It had
no durable history, future schedule or way to distinguish due review from practice.
ADR 0002 already calls for Drift as the offline storage layer.

## Decision

- Use one Drift SQLite table, `review_memories`, keyed by local account owner and
  content card ID. A null due timestamp means an unlocked card has not been reviewed.
- Correct due answers advance through intervals of 1, 3, 7, 14 and 30 days. A wrong
  answer resets the card and schedules it in 10 minutes. Missed cards still return
  within the current session. Relearning them immediately does not advance the
  persisted interval again.
- Store timestamps as UTC epoch milliseconds. A due timestamp is inclusive.
- Due sessions save each answer before Next is enabled. An unsuccessful local write
  exposes Retry and keeps the current feedback. Database transactions prevent
  repeated submissions from advancing a future card.
- Extra practice runs the same learning queue without writing the schedule.
- Cache unlocked card IDs. Resolve their factual content and language from the
  existing bundle, so the cached collection remains accessible when the server is
  unreachable. Newly pending visits also unlock their bundled cards.
- Partition accounts using the JWT subject solely as a local cache key. Token
  refresh preserves the key; changing accounts resets the current session. The
  backend remains responsible for token verification and authorisation.
- Keep generated `.g.dart` files ignored. Generate the schema in CI and during
  setup. Bundle the matching official Drift worker and SQLite WASM files for web.

## Limits and consequences

This implements local learning progress, with no XP or coin rewards. It does not
introduce cloud synchronisation or a new backend endpoint. Account history is local
to the device/browser origin and can be removed by clearing app/browser storage.
Only cached review access is persisted here; the existing demo client's museum
visits and balances remain in memory.

The first uncached deck can still wait for existing server visit data. Once unlocked,
the collection uses local storage and bundled exercises. Native Android/iOS release
builds remain a separate device verification step.
