# ADR 0001 — Monorepo, Flutter client, FastAPI backend

- Status: accepted
- Date: 2026-09-30

## Context

Six-person university team, one semester, graded by a demo every 2–3 weeks. Everyone
knows Python well; nobody is strong in Flutter. Target is Android first, iOS later.

## Decision

One monorepo containing `app/` (Flutter), `backend/` (FastAPI), `content/` (YAML),
`tools/`, `docs/`. Backend is FastAPI + SQLAlchemy 2.0 + Alembic + Pydantic v2 on
PostgreSQL, with Redis for leaderboards and queues. Deployment via Docker Compose.

## Rationale

- Python backend matches the team's existing skill, so the unfamiliar Flutter work is
  the only learning curve rather than one of two.
- FastAPI has the best LLM-generation ergonomics of the plausible options, which matters
  because much of the code will be LLM-drafted and then human-reviewed.
- A monorepo keeps the app, the API contract and the content in one reviewable history.
  With six people and fourteen weeks, cross-repo version skew is a cost with no benefit.

## Rejected alternatives

- **Supabase / Firebase**: fastest to a demo, but hides the architecture work the course
  is grading, and makes the backend contribution hard to attribute to team members.
- **Dart backend (Serverpod, dart_frog)**: one language is appealing, but the ecosystem
  is small and LLMs know it far less well, so it would slow the whole team down.
- **Go**: good fit for realtime, but nobody knows it and we barely need realtime.
- **Microservices**: no.
