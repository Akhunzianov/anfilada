# 00 — Start here

Orientation for an agent that has just been dropped into this repository.
Read `../../AGENTS.md` first if you have not.

## The tree

```
anfilada-draft/
├── AGENTS.md              ← source of truth for agents
├── app/                   ← Flutter client
│   ├── lib/
│   │   ├── core/          ← api client, storage, sync, config, routing
│   │   ├── design/        ← design system: colours, spacing, shared widgets
│   │   ├── features/      ← one directory per feature slice
│   │   └── l10n/          ← ARB translation files (app_en.arb, app_ru.arb)
│   └── test/
├── backend/
│   ├── src/anfilada/
│   │   ├── api/routes/    ← FastAPI routers, one module per resource
│   │   ├── core/          ← config, security, errors
│   │   ├── db/            ← engine, session, base
│   │   ├── models/        ← SQLAlchemy ORM models
│   │   ├── schemas/       ← Pydantic request/response models
│   │   └── services/      ← business logic; routers stay thin
│   ├── migrations/        ← Alembic
│   └── tests/
├── content/
│   ├── schema/            ← JSON Schema for content files
│   └── courses/           ← the actual Hermitage content, bilingual YAML
├── docs/
│   ├── adr/               ← architecture decision records
│   └── agents/            ← you are here
└── tools/                 ← validators, team scripts
```

## The three layers you need to keep straight

**Content is data, not code.** Halls, exhibits, courses and exercises live in
`content/` as YAML, validated against a schema in CI, and seeded into Postgres.
Adding a new exercise should require zero Dart and zero Python. If you find yourself
writing a new Flutter screen to add a new quiz question, you have misunderstood the
architecture — read `05-content-authoring.md`.

**Activity types are a closed set.** There are four renderers in the app
(`guess_year`, `find_detail`, `attribution`, `timeline_sort`). Content picks among them.
Adding a *fifth type* is a real feature with an ADR. Adding the *five hundredth exercise*
of an existing type is a content-only change.

**The server owns progression.** The client reports events ("I checked into hall X",
"I answered exercise Y correctly"). The server decides what that is worth and appends
to a ledger. The client never sends "my XP is now 4300".

## Non-obvious project constraints

These are the things that are expensive to discover late:

- **Offline is not optional.** The Hermitage has metre-thick walls and poor connectivity.
  Everything that happens while the user is physically inside the museum must work with
  the network off, queueing events locally for later sync. Retrofitting this is a rewrite.
- **Physical position cannot be detected.** No indoor GPS, no beacons, no museum
  partnership. A hall check-in is proven by answering a question that can only be
  answered by looking at the room. See ADR 0004.
- **We are not fighting cheating.** The museum publishes panoramas of every hall online,
  so any physical check-in can in principle be done from a sofa. Rather than building
  anti-cheat, we made virtual visiting a legitimate lower-reward mode. Do not add
  anti-cheat mechanisms.
- **Demos every 2–3 weeks are the actual deliverable.** Prefer a thin, working, visible
  vertical slice over a complete invisible subsystem. If you must choose between
  correctness of an edge case and having something on screen, get it on screen and write
  down the edge case.
- **The team is strong in Python and new to Flutter.** Dart code should be conservative
  and boring. Avoid advanced patterns, code generation beyond what Riverpod and Drift
  already require, and anything a Flutter beginner could not read.
- **Do not add anti-cheat, analytics SDKs, crash reporters, or telemetry** without an ADR.
  This is a university project with real users' data implications and a grading rubric,
  not a growth product.

## Where the facts come from

The Hermitage publishes an online virtual visit with panoramas and per-exhibit
descriptions for effectively every hall. That is the primary source for content.

Rules for using it:

- Record the source URL in the content file for every hall and exhibit. No exceptions.
- Reference images by URL; do not commit a scraped mirror of their image library.
- When ingesting, be polite: cache locally, rate-limit, run the ingest once and commit
  the result rather than re-fetching in CI.
- If you cannot find a fact, leave the field empty and flag it in your report. Never
  guess a date, an attribution, or a hall number.

## Your first move in any session

1. Read `../../AGENTS.md`.
2. Read `02-slices-and-ownership.md` and confirm which files your task allows you to touch.
3. Read the conventions file for the language you are about to write.
4. Read `06-definition-of-done.md` so you know what "finished" means here.
