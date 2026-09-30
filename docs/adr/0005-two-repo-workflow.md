# ADR 0005 — Draft repo for agent work, clean repo as the graded artefact

- Status: accepted
- Date: 2026-09-30

## Context

The course requires every one of the six members to contribute roughly equally, and the
graded repository's history is part of how that is assessed. LLM assistance is permitted,
but we want no agent-authored commits and no exploratory mess in the graded history.

## Decision

Two repositories with an identical directory layout:

- `sainprpg-draft` — agents work here. Messy history is expected. All agent guidance
  (`AGENTS.md`, `docs/agents/`, vendor pointer files) lives here and only here.
- `sainprpg` — the graded repo. Humans only. Each of the six owns a vertical slice, and
  the slice owner is the person who reviews, runs, understands and commits that work.

Transfer uses `git checkout --patch draft/main -- <path>` from the clean repo, which gives
hunk-level chunking into reviewable commits for free. `CODEOWNERS` mirrors the slice table.
`tools/commit_balance.py` is run weekly so imbalance surfaces early enough to fix by
redistributing work.

## Rationale

The draft repo is a scratchpad, not a ghostwriter. What makes this legitimate — and what
makes it survive a supervisor asking a member "explain this file" — is that ownership is
real: slices are assigned per person, each person drives the agent on their own slice, and
the manual hunk-by-hunk pass *is* the review. Vertical slices spanning app and backend
mean commit parity falls out of the work distribution rather than being manufactured.

## Consequences

- Agents must keep changes small and cohesive, and must never mix refactors with features,
  or hunk-level upstreaming becomes unusable.
- The clean repo `.gitignore` blocks agent config files as a safety net.
- Slice boundaries are load-bearing and cannot be changed casually.
