# ADR 0005 — Draft repo for experiments, clean repo as the graded artefact

- Status: accepted
- Date: 2026-09-30

## Context

The course requires every one of the six members to contribute roughly equally, and the
graded repository's history is part of how that is assessed. We want room to experiment,
but no exploratory mess in the graded history.

## Decision

Two repositories with an identical directory layout:

- `anfilada-draft` — experiments, spikes and abandoned attempts. Messy history is
  expected.
- `anfilada` — the graded repo. Each of the six owns a vertical slice, and the slice
  owner is the person who reviews, runs, understands and commits that work.

Transfer uses `git checkout --patch draft/main -- <path>` from the clean repo, which gives
hunk-level chunking into reviewable commits for free. `CODEOWNERS` mirrors the slice table
in `docs/slices-and-ownership.md`. `tools/commit_balance.py` is run weekly so imbalance
surfaces early enough to fix by redistributing work.

## Rationale

Ownership is real: slices are assigned per person, each person works on their own slice,
and the manual hunk-by-hunk pass is the review. Vertical slices spanning app and backend
mean commit parity falls out of the work distribution rather than being manufactured.

## Consequences

- Changes in the draft must stay small and cohesive, and must never mix refactors with
  features, or hunk-level transfer becomes unusable.
- Slice boundaries are load-bearing and cannot be changed casually.
