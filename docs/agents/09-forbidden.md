# 09 — Forbidden

Everything here will get work rejected. Grouped by how much damage it does.

## Will break the team's grade

1. **Committing or pushing to the clean repo (`anfilada`).** Humans only, always.
2. **Adding an AI attribution trailer** to any commit message, in any repo:
   `Co-Authored-By: <AI>`, "Generated with …", or similar.
3. **Committing agent config into the clean repo**: `AGENTS.md`, `CLAUDE.md`,
   `.cursorrules`, `.cursor/`, `GEMINI.md`, `.windsurfrules`, `.rules`, `docs/agents/`.
4. **Reporting a check as passed when you did not run it.** See `06-definition-of-done.md`.
5. **Inventing facts about the Hermitage** — dates, attributions, hall numbers, exhibits.
   Cite a source or leave it empty and flag it.

## Will break other people's work

6. **Editing files outside your assigned slice** without flagging it.
7. **Renaming or moving shared files** (`main.py`, `router.dart`, `api_client.dart`,
   ARB files) — flag the need instead.
8. **Rewording or deleting another slice's translation keys.** Add your own, namespaced.
9. **Drive-by reformatting** or import reordering in files you only touched in one place.
   It buries the real diff and makes hunk-by-hunk upstreaming impossible.
10. **Mixing a refactor with a feature** in one branch.
11. **Hand-writing an Alembic migration** unless you are slice 6.
12. **Force-pushing** or rewriting `main` in the draft repo.

## Will get reverted at review

13. **Adding a dependency** without approval. Ask, with a one-line justification and what
    you would do without it. This includes transitively heavy packages.
14. **Adding a new service, container, queue, or external SaaS.** Monorepo, Postgres,
    Redis. That is the whole list.
15. **Hardcoding content** in Dart or Python instead of `content/`.
16. **Hardcoding user-visible strings** instead of ARB.
17. **Hardcoding colours, spacing, font sizes** instead of `design/tokens.dart`.
18. **Client-computed XP or currency.** The client sends events; the server decides value.
19. **Storing a mutable balance column.** Balances are derived from the append-only ledger.
20. **Network calls on an in-visit code path.** Local-first, outbox, sync later.
21. **Mocking the database** in backend tests. Use the transactional test DB.
22. **Weakening a test** to make it pass — loosened assertions, `skip`, `xfail`,
    increased tolerances, or deleting a case. Fix the code or report the blocker.
23. **Disabling a lint rule, type check, or CI step.** If a rule is genuinely wrong,
    that is an ADR, not an inline ignore.
24. **Adding analytics, telemetry, crash reporting, or anti-cheat.** Needs an ADR;
    default answer is no.
25. **Speculative abstractions** — a base class with one subclass, a strategy pattern
    with one strategy, a config option nobody sets. Three similar lines are fine.
26. **Backwards-compatibility shims.** Nothing is released; there are no external
    consumers. Delete, do not deprecate.
27. **Golden tests, custom painters, custom render objects** before Sprint 4.
28. **Comments that explain what the code does**, or that reference the task that
    produced them. Comment only a non-obvious *why*.

## Requires a human decision, so stop and ask

- Anything touching real users' personal data beyond email and a display name.
- Anything that scrapes at volume, ignores `robots.txt`, or rehosts museum images.
- Any change to the auth or token model.
- Any destructive migration (dropping a column or table).
- Any change to the repo topology or the slice boundaries.
