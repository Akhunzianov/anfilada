# ADR 0003 — XP and currency as an append-only, server-authoritative ledger

- Status: accepted
- Date: 2026-09-30

## Context

XP, currency and cosmetics are the retention mechanic. The client is offline much of the
time and will retry submissions, so double-awarding is a realistic failure. A stored
mutable balance plus unreliable sync is the classic way to corrupt a game economy.

## Decision

A single append-only `ledger_entry` table. Balances are derived by summing entries, never
stored mutably. The client submits **events** (`hall_checkin`, `exercise_correct`,
`duel_won`), never amounts; the server maps events to values in one place
(`services/ledger.py`). Every entry carries a client-supplied idempotency key, unique per
user, making replay safe. Corrections are compensating entries, never updates or deletes.

## Consequences

- Any endpoint accepting an XP amount from the client is a bug.
- Every progression test must assert that a duplicate submission awards exactly once.
- Reward rebalancing is a one-file change, and history explains any balance.
- If summing ever becomes slow, we add a rebuildable cache — with its own ADR. Not before.
