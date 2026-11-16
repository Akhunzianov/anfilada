# ADR 0018: Connected adventures, a collection room and friend puzzles

Status: accepted, 2026-11-09.

## Evolving case board

A compact four-piece postcard on the adventure map changes as clues are earned.
The expanded board provides clue sketches and candidate status. Uninvestigated
possibilities reveal neither their names nor their details. The table remains a
promising lead until the final deduction is correct; four clues alone do not close
the case. State derives from the current run's checkpoint, never historical XP.

## Museum-to-home epilogue

Completing a museum story records its task IDs in an account-scoped local visit
memory. Existing saved postcards supply a fallback. The finale and Home map can
open a short epilogue recalling up to three actual observations from that visit.
Relevant bundled artworks can be shown at home; they remain hidden in museum tasks.

The epilogue has its own checkpoint keyed by the source visit, preserving the main,
daily and case chapters. It is explicit reward-free recall: solving it does not
report another museum task, create a physical visit, alter SRS or award duplicate
XP/coins. The selected visit snapshot remains fixed if another museum visit occurs.

## Guided choice

Vasily offers two leads at the case opening: start with the portrait or the table.
Both routes inspect all three paintings before evidence and deduction. The two first
paintings are in room 249; the choice does not create extra museum backtracking.
The selected order is persisted for that case run and cannot change after starting.
Existing progress defaults to the original portrait-first order and keeps its ID.

## Vasily's room

Profile opens a pixel room containing earned discovery frames, collection trophies,
saved postcards and Vasily in his equipped outfit. Empty frames disclose no future
answers. Frames open the original-artwork view; postcards open the saved souvenir.
The room renders from bundled/local state. Purchasing remains in the existing shop.
It contains no level road or storyline dashboard.

## Friend challenges

Completed supported home puzzles expose Copy challenge link. The URL contains only
an opaque, stable ten-character puzzle code; it strips query parameters and userinfo.
No names, tokens, scores or answers are serialized. Public-code uniqueness is checked
in content validation. Only independent home puzzle types without prerequisites are
shareable. Museum questions, creative checklists and case deductions are excluded.

A fresh web launch honours only the dedicated challenge hash route. The friend plays
without registration, using a transient local checkpoint. Solutions appear after
success. Friend play never touches the reward journal, wallet, story checkpoints or
SRS. There is no live matchmaking, messaging integration or new backend endpoint.

This is a normal client-side educational puzzle, not answer encryption or anti-cheat:
the bundle necessarily contains the puzzle data. The app still hides solutions in
its UI until completion. For friends on other devices the app must have a reachable
hosted address; the copy dialog explicitly explains localhost's limitation. No site
is deployed or made public as part of this implementation.

## Validation

Both full case orders, museum completion → personalised epilogue, reward isolation,
locked room frames, room-to-artwork return, opaque-link handling, anonymous play and
320/390/1366 layouts in both languages are covered by widget/content tests. Existing
reward amounts, task IDs and backend behaviour remain unchanged.
