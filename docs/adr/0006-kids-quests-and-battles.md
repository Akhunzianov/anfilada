# ADR 0006 — Kids and teens: quests, stories and battles

- Status: accepted
- Date: 2026-10-03

## Context

Feedback from the first demo: the target audience is kids and teenagers, and the app felt
academic — remembering dates is not what makes a child enjoy a museum. They asked for
playful tasks that make kids explore the rooms physically ("find a bird in a painting"),
true stories about the art along the way, and an online mode to battle friends. They
also asked us to deliver faster.

## Decision

1. **Quests** — a new activity, separate from the four exercise types in
   05-content-authoring.md (which stay for review). A quest is a multiple-choice task with
   a mode:
   - `hall`: answerable only by looking around the room ("find the painting where
     someone left a crab on the table — what fell over next to it?"). Its picture is
     shown only after solving, so the app does not give the answer away.
   - `anywhere`: the picture is shown with the question ("what is the old woman wearing
     on her nose?"), so it can be played online and in battles.

   Solving a quest unlocks a one- or two-sentence true **story** about the work. Quests
   live in `content/courses/<course>/quests.yaml` (schema `quest.schema.json`). The
   answer must be checkable from `source_url` (usually the painting's image page), the
   story from `story_source_url`. Nothing is invented, as before.

   Quest completions are events in the same offline outbox as check-ins (`kind: "quest"`
   in `/visits/sync`), so they work with no signal and cannot double-award. The server
   decides the reward (`QUEST_SOLVED` in `services/ledger.AWARDS`).

2. **Battles** between two players, over five rounds drawn from the course's
   guess-the-year exercises and `anywhere` quests:
   - **async**: one player starts a battle and gets a short code; a friend joins and
     plays the same rounds whenever they can.
   - **live**: both play at the same moment over a WebSocket, with a round timer and a
     speed bonus. This is the one use of WebSockets the project allows.

   The server holds the answers and scores; the client never sends points. Rewards use
   the existing `DUEL_WON` / `DUEL_PLAYED` events, once per battle per player.

3. **Accounts**: email and password now (the existing `/auth` endpoints), Yandex ID
   later. The session is kept on the device so a child signs in once.

4. **Server for demos** runs on a laptop on the local network (`backend/run_local.py`,
   SQLite), seeded from `content/`. No hosting yet.

## Consequences

- Tone changes: Vasily narrates, prompts speak to a child, rewards are frequent.
- Collecting emails from minors raises consent questions; to be revisited before any
  public release (guest accounts or parental consent).
- The live battle state lives in one server process. Running several instances needs
  Redis pub/sub, which is already in the stack.
- Slice 6 must add Alembic migrations for the new tables before a Postgres deploy.
