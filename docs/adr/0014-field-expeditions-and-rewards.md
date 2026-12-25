# 0014 — Offline field expeditions and adventure rewards

Status: accepted, 2026-11-09.

## Problem

A painting reproduced beside its museum question removes the reason to find the real
work. A fixed level stack also gives visitors no help choosing what to see. Unrelated
coins, trophies and activities do not explain why someone should continue playing.

## Decision

A museum visit starts with Vasily asking for an interest, the visitor's reported room
(or entrance) and a small/long visit. A deterministic local planner selects sourced
field tasks, starting in that room and preferring unfinished discoveries. Plans are
frozen until the player explicitly changes them. They are curated room sequences,
not indoor positioning, shortest paths or live opening information. Room numbers,
a bundled second-floor plan, signs and staff are the navigation aids. Visitors can
replan when a room is unavailable. There is no runtime LLM or network dependency.

Museum tasks have no painting asset. Each asks a factual question answerable by
finding an exhibit, inspecting a visible detail, comparing a viewpoint or reading
its label. Room arrival and putting the phone away never award points. Wrong
answers retain progress and show a location/detail hint without revealing the
solution. Only the correct answer completes the level and enters the reward journal;
the demo client and server validate the same answer list. Solutions and explanations
are available after completion. Creative home tasks may keep self-report checklists.
Museum questions never invoke the higher physical-check-in reward and do not prove
location. Children may answer with an adult; no running, touching or flash is needed.

The question edition uses a new museum checkpoint identity (`questions2`): old
checkbox checkpoints cannot auto-complete a question. Existing wallet, purchases,
home chapters and activity history are preserved. Stable task reward IDs also prevent
collecting a second reward for an already rewarded museum task.

Home is single-player. All required tasks can be completed independently, with
Vasily as an NPC guide or opponent. Creative activities never require another person
to guess, judge, perform a role or view a collection. Speaking aloud is optional.

Home keeps the existing chapter and appends a three-round cat battle, an exhibition
of three paintings with a saved title, a simplified primary-colour laboratory and
three off-screen creative activities. A separate daily three-task selection retains
its own checkpoint and does not replace the main chapter. Checked levels have
read-only reviews; reviews and failed battles cannot mint another reward.

Content lives in `content/expeditions/catalogue.json` and is exported into the app
bundle. Official museum sources are recorded; new researched material remains
`verified: false` until a human checks it. Validation rejects museum painting previews,
unknown rooms, missing locales and invalid battle answers.

## Economy and persistence

A new task earns 20 XP and 4 coins once ever. Distinct completed tasks count toward
calendar goals: 1/day (+30 XP, 6 coins), 5/week (+100 XP, 20 coins), 15/month
(+300 XP, 60 coins). Days use Europe/Moscow; weeks begin Monday. Repeating a task on
a later day counts as activity without another task reward. An active-day streak
continues through yesterday, with no currency penalty for a break. Six derived badges
show explicit requirements and unlock on the same activity journal.

Every 100 XP advances an explorer level. XP unlocks outfits; coins purchase them.
Five new pixel outfits join the original three: scarf, beret, detective, astronaut and
royal cape. Purchase level checks run on both server and demo client.

`/adventures/sync` accepts known task IDs, outcomes and client UUIDs, never amounts.
The server validates outcomes, dates and idempotency, then writes the existing
append-only ledger. Stable task/period keys prevent repeated bonuses; account row
locking serializes PostgreSQL awards. Existing migrations need no new tables.

Museum tasks save to an owner-scoped local journal. In server builds, automatic
sync runs on startup, after changes, on resume and when connectivity returns.
Both guests and registered players use the same authenticated endpoints.
Pending estimates cannot be spent. The built-in
demo client applies the same rules locally and persists them. A failed network request
keeps pending activity across restarts. Account/generation checks prevent in-flight
responses from overwriting another account. Outcomes more than 31 days old require
review rather than automatic award. Exhibition titles and artwork choices remain
on the current device; the server stores the completion, not that creative artefact.

Native pixel Vasily now walks, thinks and celebrates in the corresponding task stages.
All states and outfits respect reduced motion and the shared app theme.
