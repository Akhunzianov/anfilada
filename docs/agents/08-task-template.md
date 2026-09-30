# 08 — Task and report templates

## Template for a human writing a task

Copy this into the task description. Vagueness here is the main cause of bad agent output.

```markdown
## Slice
Slice N — <name>. Files you may edit: <paths, or "as listed in 02-slices-and-ownership.md">

## Goal
One or two sentences on the user-visible outcome.

## Why
What this unblocks, or which demo it is for.

## Acceptance criteria
- [ ] ...
- [ ] ...

## Out of scope
Explicitly list what not to do. This is the most valuable section.

## Notes
Existing code to follow as a pattern, sources for content, known gotchas.
```

## Template for the agent's final report

End every task with this. The person who upstreams your work reads only this and the diff.

```markdown
## What I changed
- `path/to/file.py` — one line on what and why
- `path/to/other.dart` — ...

## Out-of-slice edits
None.
<or: `backend/src/sainprpg/main.py` — registered the new router, 2 lines added. Slice 6 should be aware.>

## Verification
- `uv run pytest` — 34 passed  ✅ (ran it)
- `uv run ruff check .` — clean ✅ (ran it)
- `uv run mypy src` — clean ✅ (ran it)
- `flutter analyze` — ❌ NOT RUN, Flutter SDK not available in this environment. A human must run it.

## What a reviewer should look at closely
The idempotency path in `services/visit.py` — I chose to key on (user_id, hall_id, day)
rather than a client UUID because <reason>. Worth a second opinion.

## Not done / follow-ups
- A migration is needed for the new `visit_event` table. Slice 6.
- The `en` translation for `visit.checkinFailed` is a first draft; needs a native check.

## Suggested upstreaming order
1. model + migration flag
2. service + its tests
3. route + route tests
4. app-side repository and screen
```

## Rules for the report

- **Be honest about what you did not run.** An unrun check marked ✅ is the single most
  damaging thing you can do here, because it is discovered at a graded demo.
- List every out-of-slice edit. Silence here breaks other agents' work.
- If you guessed at a fact, an API shape, or a requirement, say so under "reviewer should
  look at closely". Flagged uncertainty is cheap; discovered uncertainty is not.
- If you could not finish, say what is missing and what you would do next. A clear
  partial result is more useful than a padded complete-sounding one.
