# 01 — Workflow

## Branch naming

One branch per task, in the draft repo:

```
slice/<slice-number>-<short-topic>
```

Examples: `slice/3-hall-checkin`, `slice/5-async-duel-scoring`.

Never work directly on `main` in the draft repo. `main` in draft is the integration
branch: it should always be green, because it is what humans read from when upstreaming.

## Commits in the draft repo

Draft history is allowed to be messy — that is the entire point of having a draft repo.
Commit as often as you like, with whatever granularity helps you. Two constraints only:

1. **No AI attribution trailers.** No `Co-Authored-By: <any AI>`, no
   "Generated with …" footer. Not in draft, not anywhere. The clean repo must never
   inherit one by accident, and the cheapest way to guarantee that is to never write one.
2. **Message must say what and why**, one line minimum. `wip` is not acceptable even in
   draft, because a human has to read this history later to work out what to upstream.

## The task lifecycle

```
human writes task  →  agent works on slice/* branch in draft
                   →  agent reports (template in 08-task-template.md)
                   →  human reviews, runs it, understands it
                   →  human upstreams to clean repo as their own commits (07-upstreaming.md)
                   →  human opens PR in clean repo, another human reviews
```

The agent's job ends at "reports". You do not open pull requests, you do not merge,
and you do not touch the clean repo.

## Sprint cadence

Demos every 2–3 weeks; the demo *is* the grade. Consequences for how you work:

- There is a `docs/demo-script.md` naming what must be clickable at the next demo.
  If your task is not on the path to that, it is lower priority than you think.
- Never leave `main` in draft broken overnight. Someone may be preparing a demo build.
- Feature work that cannot be demonstrated should be behind a flag in
  `app/lib/core/feature_flags.dart` and off by default.

## When you are blocked

Stop and report. Do not:

- edit files outside your slice to unblock yourself
- add a dependency to work around a missing piece
- stub out a test so the suite goes green
- invent content facts to fill a schema field
- disable a lint rule, a type check, or a CI step

All five of those cost the team more than the delay does. Report the blocker with
enough detail that a human can resolve it in one step.

## Parallel agents

Several agents may be working in this repo simultaneously, one per slice. That only
works if the slice boundaries in `02-slices-and-ownership.md` are respected absolutely.
Assume another agent is editing the files you do not own, right now.
