# 0020 — Connected case reveal and response-specific guidance

Status: accepted

The postcard case is the reference complete adventure for Museum and Home. Build
on existing task IDs, frozen opening choices, checkpoint persistence and rewards.

- Fresh Home guests default to this five-clue case. A saved chapter preference or
  existing Home checkpoint takes precedence; exercise tests explicitly select their
  older chapter and fresh-guest tests cover the production default.
- Each earned clue changes Vasily's contextual line. Context uses this run's
  checkpoint and the actual chosen order, not global discoveries from other runs.
  Order-dependent stock reactions are suppressed; final deduction praise remains.
- The ending reconstructs the four clues, reveals the original artwork and its
  restored caption, then explains the fictional case. A finite animation has skip
  and replay controls; reduced motion renders the complete reveal immediately.
  It is available only after the deduction checkpoint. Replaying is presentation
  only and never writes a completion or reward. Existing souvenir flow follows.
- Museum guidance highlights room number/name first and a sourced label/observation
  instruction second. It uses the existing offline floor plan and declared room
  data, without inventing turn-by-turn navigation or live availability. Detours
  remain resumable overlays, never automatic completion of missing case clues.
- Selected observation and deduction questions have bilingual `response_hints`
  keyed by wrong option index. Evidence tasks use the incorrectly chosen clues,
  not the submission-failed marker, to select feedback. Hints direct comparison
  rather than exposing correct indices. Requested closer hints stay available.
- Keep empirical participant results separate from developer inspection and
  automated checks. The user requested the observer script for a later session;
  no participant or on-site results are claimed.

No new dependency, backend endpoint, account requirement or telemetry is needed.
Museum facts remain unverified until human editorial/on-site checking is performed.
