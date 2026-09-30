# ADR 0002 — Offline-first client with a local outbox

- Status: accepted
- Date: 2026-09-30

## Context

The core experience happens inside the State Hermitage Museum: a masonry building with
metre-thick walls and unreliable mobile connectivity. Users will be mid-course when they
lose signal.

## Decision

The client is offline-first. Course content is downloaded to Drift (local SQLite) when a
user starts a course. Every user action during a visit is written to a local **outbox**
table with a client-generated UUID v4 idempotency key, and the UI updates from that local
write immediately. A background sync flushes the outbox to the server, which treats
repeated idempotency keys as no-ops.

## Consequences

- No screen reachable during a visit may depend on a network call.
- All progression endpoints accept batches and must be safe to replay.
- The server is authoritative on reward values; the client's optimistic display may be
  corrected on sync, so the UI must tolerate a balance changing after the fact.
- This must be built in Sprint 1. Retrofitting offline behaviour onto an online-first
  app is a rewrite, not a refactor.
