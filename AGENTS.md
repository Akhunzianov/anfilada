# AGENTS.md — read this first

You are working in **anfilada-draft**, the *draft* repository of the Anfilada project.

This file is the single source of truth for all AI coding agents regardless of vendor
(Claude Code, Cursor, Copilot, Gemini, Windsurf, Aider, Codex, or anything else).
Tool-specific files in this repo are thin pointers back to this one. If you were given
a different instruction file, it defers to this document.

If you read nothing else, read the eight rules in "Non-negotiables" below.

---

## 1. What this project is

A mobile app that gamifies visiting museums and places in Saint Petersburg —
roughly "an RPG crossed with Duolingo". The first module is the State Hermitage Museum.

The user journey we are building:

1. Ask **"At the museum or at home?"** on opening. The audience is schoolchildren
   and preschoolers. Home adventures are single-player: every required task must be
   completable alone, with Vasily as the virtual guide/opponent. Never require a
   companion, role swapping, an audience or human judging at home. Evidence, matching
   and multi-detail hunts are data-driven puzzle types; museum versions never show
   artwork previews. See `docs/new-adventure-content.md` for the expanded catalogue. Younger children
   visit the museum with an accompanying adult.
2. Open the full-screen pixel **Your adventure** map for that location. Choose a
   museum/story. The first unfinished level opens its task; checked levels show
   read-only solutions and later levels stay locked. Answered tasks show feedback
   and a Next task action that advances directly; the footer opens the map. Keep museum choices off the
   opening location screen. Appearance is a saved app-wide light/dark preference.
3. Present one task at a time, with Vasily's narration, discovery and a clear Continue
   action. Use the shared pixel design system across screens. Vasily enters in a
   foreground dialogue for the first-level introduction and optional help;
   declining an introduction must not change progress, and advancing a solved
   task must not award twice. Do not show the level road or story title on tasks. Respect reduced motion. Embed the task; never send the player into a feature catalogue mid-story.
4. The middle footer destination is **Play location**: Museum/Home choices with
   animated Vasily, without a pause menu or story summary. Optional activities and
   their info sheets belong in Profile alongside the wardrobe. Keep the pixel footer (Adventure, Play location, Profile)
   across the map, tasks and supporting screens. Keep story titles, level trails and
   story progress inside Adventure; do not repeat them in Profile or Play location.
5. Keep visits, quests, review, missions, drawing, panoramas and battles available as
   supporting mechanics or deliberate standalone activities, explained with info sheets.
6. Adventure task IDs use the sourced expedition catalogue and adventure event journal.
   The server validates outcomes and awards task/calendar bonuses once; local pending
   rewards are estimates, not spendable coins. Existing standalone quests keep their outbox.
   Museum field tasks require correct, sourced observation answers; completion checklists
   are not allowed. Creative home activities may still be self-reported. Neither
   mechanism proves physical presence. See ADRs 0014 and 0015.

Connected five-task cases, the discovery notebook, solo altered-copy puzzles,
visit postcards and contextual Vasily reactions are described in ADR 0016. Museum
room guidance, resumable detours and reward-free notebook practice follow ADR 0017.
Use `python3 tools/preview_web.py` for a loopback preview without stale build caching. Keep
case prerequisites out of random routes. Never show unlocked notebook spoilers.
Altered artwork must be labelled as a game copy. Postcards are local souvenirs,
not reward events, and may only be saved after completing that museum run.

Connected case boards, frozen lead choices, reward-free visit epilogues, Vasily's
collection room and anonymous friend puzzles follow ADR 0018. Never award another
museum visit for home recall or friend play. Shared URLs contain an opaque public
puzzle code only; exclude identities, tokens, answers and prerequisite-dependent tasks.

Personal postcards, duration choices, labelled wrong hunches, local-only narration and
room arrangement follow ADR 0019 and `docs/personal-adventures.md`. Never export
editing controls or offer unearned room items. Do not silently select remote voices.

The connected reference case and response-specific guidance follow ADR 0020. Reveal
art only after the final deduction; derive dialogue from this run, preserve alternate
lead order, and do not report developer inspection as participant testing.

Read `docs/adr/0013-story-first-experience.md` and `docs/story-first-plan.md` for the
current product direction. They supersede the earlier 13-step tour and menu-first
onboarding. Stories must be completable offline by a fresh guest without a name form.

The mascot is **Vasily**, a pompous Hermitage cat who believes he owns the Winter Palace.
Cosmetics are outfits for him, not for the user's avatar.

Read `docs/agents/00-start-here.md` next for the orientation tour, then the specific
guide for the area you were asked to work in.

## 2. Repository topology — this matters

There are **two** repositories:

| Repo | Role |
|---|---|
| `anfilada-draft` (this one) | Where agents work. Messy history is fine. All agent guidance lives here. |
| `anfilada` (clean) | The graded repository. **Humans only.** Every commit is authored, reviewed and understood by a team member. |

**You never commit to the clean repo. You never push to the clean repo. You do not
add agent attribution trailers (`Co-Authored-By`, `Generated with …`) to any commit
message anywhere.** Humans move reviewed work across using the process in
`docs/agents/07-upstreaming.md`.

The two repos have an identical directory layout so that file paths match exactly
when work is transferred. Do not reorganise the tree without an ADR.

## 3. Non-negotiables

1. **Stay inside your slice.** You will be told which slice you are working in
   (see `docs/agents/02-slices-and-ownership.md`). Do not edit files owned by another
   slice. If your task seems to require it, stop and report the conflict instead.
2. **Never commit to or push to the clean repo**, and never add AI attribution trailers.
3. **Tests before implementation** for backend logic. See `docs/agents/06-definition-of-done.md`.
4. **All user-facing content and strings are bilingual (ru + en).** A missing translation
   is a build failure, not a TODO.
5. **The in-museum experience must work offline.** Never add a network call to a code
   path that runs while the user is inside a museum. See `docs/agents/04-conventions-flutter.md`.
6. **XP and currency are server-authoritative and append-only.** The client never
   computes a balance it then sends to the server. See `docs/agents/03-conventions-backend.md`.
7. **Do not invent factual content about the Hermitage.** Halls, exhibits, dates and
   attributions must come from a cited source recorded in the content file. If you do
   not have a source, leave the field empty and flag it. A wrong date in a quiz is worse
   than a missing one.
8. **Ask before scope-expanding.** No new dependencies, no new services, no refactors
   beyond the task, no speculative abstractions. Three similar lines beat a premature
   abstraction.

## 4. Commands

Run these from the repository root.

```bash
# Backend
cd backend && uv sync                  # install
uv run pytest                          # tests
uv run ruff check . && uv run ruff format --check .
uv run mypy src
uv run uvicorn anfilada.main:app --reload   # dev server on :8000

# Content
uv run python tools/validate_content.py     # schema + bilingual completeness

# Flutter app
cd app && flutter pub get
flutter analyze
flutter test
flutter run

# Team health
python3 tools/commit_balance.py
```

If a command fails because a tool is missing, say so in your report. Do not silently
skip verification and do not claim a check passed that you did not run.

## 5. Tech stack — and what not to reach for

| Layer | Use | Do not use |
|---|---|---|
| App | Flutter, Riverpod, go_router, Drift (local SQLite) | Bloc, GetX, Provider-only, custom painters before Sprint 4 |
| Backend | FastAPI, SQLAlchemy 2.0 (typed), Alembic, Pydantic v2 | Django, Flask, raw SQL strings, SQLAlchemy 1.x style |
| Data | PostgreSQL, Redis (leaderboards + queues) | MongoDB, storing leaderboards in Postgres |
| Content | YAML in `content/`, validated in CI, seeded to Postgres | Hardcoding content in Dart or Python |
| Auth | JWT access+refresh; Yandex ID OAuth; email/password fallback | Sessions, third-party auth SaaS |
| Realtime | REST + push. WebSockets **only** for live duels in Sprint 4 | WebSockets for anything else |

Everything is one monorepo. We are six people and one semester: no microservices,
no service mesh, no event bus, no GraphQL.

## 6. How to do a task

1. **Read** the task, then read the guide for your slice. Confirm which files you own.
2. **Plan** briefly. State what you will change and what could break.
3. **Write the failing test** (backend) or the widget test (app).
4. **Implement** the smallest change that passes.
5. **Verify**: run the tests, the linter and the type checker. Actually run them.
6. **Report** using the template in `docs/agents/08-task-template.md`: what changed,
   what you verified, what you could not verify, and what a human reviewer should
   look at closely.

The human who upstreams your work has to explain it to a supervisor. Optimise for
their comprehension, not for cleverness. If a reviewer would need you to explain it,
it is too clever.

## 7. Code style in brief

- **Comments**: default to none. Write one only when the *why* is non-obvious — a
  hidden constraint, a subtle invariant, a workaround. Never explain *what* the code
  does; never reference the task or ticket that produced it.
- **Naming**: full words. `visited_hall_count`, not `vhc`.
- **Errors**: validate at system boundaries (HTTP input, external APIs). Trust internal
  callers. No defensive branches for states that cannot occur.
- **No backwards-compatibility shims.** This project has no released version and no
  external consumers. If something is unused, delete it rather than deprecating it.
- Backend: full type annotations, `mypy` clean. Flutter: no `dynamic`, no `!` unless
  provably non-null.

## 8. Guide index

| File | Read it when |
|---|---|
| `docs/agents/00-start-here.md` | Always, before your first task |
| `docs/agents/01-workflow.md` | Branching, commits, how a task flows |
| `docs/agents/02-slices-and-ownership.md` | Always — tells you which files you may touch |
| `docs/agents/03-conventions-backend.md` | Any Python work |
| `docs/agents/04-conventions-flutter.md` | Any Dart work |
| `docs/agents/05-content-authoring.md` | Adding halls, courses, exercises, translations |
| `docs/agents/06-definition-of-done.md` | Before you claim a task is finished |
| `docs/agents/07-upstreaming.md` | Context on how humans move your work to the clean repo |
| `docs/agents/08-task-template.md` | Writing your final report |
| `docs/agents/09-forbidden.md` | The full list of things that will get work rejected |
| `docs/adr/` | Why the architecture is the way it is |
