# ADR 0017: Guided museum movement, feedback and notebook practice

Status: accepted, 2026-11-09.

Museum tasks retain their observation questions and hide the artwork until the player
visits the discovery notebook. A room panel provides the target number, a sourced
landmark when available, a zoomable bundled floor plan and explicit arrival. Room
hotspots highlight the destination and the player's self-reported current room; there
is no inferred position, pathfinding, opening-hours feed or live closure claim.

An unavailable room can start a two-question detour in another chosen room. A separate,
owner-scoped persisted selection overlays the original visit without replacing its
plan, case run ID or checkpoint. Clearing it restores the original visit. Skipped tasks
are not solved or rewarded. A new visit chosen through the planner clears the overlay.

Hints are optional: first encourage observation, then provide the existing specific
clue on request. They never submit events or penalise the player. Successful tasks show
explanations and case-specific Vasily responses. The postcard case's ending contrasts
the three candidate paintings and distinguishes observation from an imagined story.

Unlocked discoveries open their whole artwork with a detail outline, or their room
context for architecture discoveries. Replay uses a transient checkpoint and the same
puzzle renderer; it never calls the adventure event journal, visit sync, wallet or SRS.
Museum-only questions become solo home observation practice, not physical check-ins.
Locked or unknown discovery links cannot show images or start practice.

No new service, dependency, endpoint or database migration is required. Existing task
IDs, correct answers and award amounts remain unchanged. All added copy is bilingual.
A fresh-user playtest script separates automated/developer checks from actual teammate,
child and on-site museum evidence; those human studies remain to be performed.
