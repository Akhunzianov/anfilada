# 07 — Upstreaming to the clean repo

**This document describes work done by humans.** It is here so that agents understand
the constraints their output must satisfy. As an agent you never run these commands
and never touch the clean repo.

## Why two repos

The clean repo is the graded artefact. Its history must consist of commits that each
team member authored, understands, and can be questioned about. The draft repo absorbs
all the mess: exploratory branches, agent output, abandoned attempts, noisy history.

Nothing is laundered here. The rule that makes this legitimate is that **the person who
upstreams a slice is the person who owns that slice**, they read every line, they run it,
and they can explain it. The draft repo is a scratchpad, not a ghostwriter.

## One-time setup (in the clean repo)

```bash
cd anfilada
git remote add draft ../anfilada-draft      # or the private remote URL
git fetch draft
```

## Upstreaming a slice

```bash
cd anfilada
git fetch draft
git switch -c slice/3-hall-checkin

# Pull across hunk by hunk — this is the chunking mechanism.
# You are prompted per hunk: y to stage, n to skip, s to split, e to edit.
git checkout --patch draft/main -- backend/src/anfilada/services/visit.py

# Review what you just took, in full, before committing.
git diff --cached

git commit -m "feat(visit): award XP for verified hall check-in"
```

`git checkout --patch` is the whole tool. It gives you hunk-level selection for free,
so one draft branch becomes as many clean, reviewable commits as the change deserves.
Resist the urge to build automation around this early — the manual pass *is* the review,
and it is the step that makes the work genuinely yours.

## Rules for clean-repo commits

- Conventional commits: `feat(scope):`, `fix(scope):`, `test(scope):`, `docs(scope):`,
  `chore(scope):`, `refactor(scope):`.
- One logical change per commit. Tests belong in the same commit as the code they cover.
- **No AI attribution trailers of any kind.**
- No agent config files: `AGENTS.md`, `CLAUDE.md`, `.cursorrules`, `.cursor/`,
  `GEMINI.md`, `.windsurfrules`, `docs/agents/` stay in draft. The clean repo's
  `.gitignore` blocks them as a safety net.
- Every PR gets a review from a different team member than the author.
- Do not upstream a commit you could not explain if asked "why this line?".

## Balance

Run `python3 tools/commit_balance.py` weekly in the clean repo. The course requires
roughly equal contribution from all six members. Discovering an imbalance in week 12
cannot be fixed; discovering it in week 4 can. If one slice is much smaller than the
others in practice, rebalance the *work*, not the commit padding.

## What this means for you as an agent

- Keep changes **cohesive and small**. A branch that touches 30 files across 4 concerns
  is painful to upstream and will probably be partly discarded.
- **Never mix refactors with features.** The human cannot separate them at hunk level
  without re-reading everything.
- Keep your diffs readable: no drive-by reformatting, no reordering imports across a
  file you only touched in one place. Formatting noise buries the real change and makes
  hunk-by-hunk review useless.
- Write your report (`08-task-template.md`) so the owner knows exactly which files to
  pull and in what order.
