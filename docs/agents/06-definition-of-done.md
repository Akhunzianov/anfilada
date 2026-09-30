# 06 — Definition of done

A task is done when **a human can commit it to the clean repo and defend it to a
supervisor**. Not when the code exists.

## Universal gate

- [ ] The change is confined to the slice you were assigned, or every out-of-slice
      edit is called out explicitly in the report.
- [ ] Tests exist for the new behaviour, and they fail without your change. If you did
      not verify they fail without the change, you do not know they test anything.
- [ ] You **ran** the tests, the linter and the type checker, and they pass. If a tool
      was unavailable, say which and that you could not run it. Never report a check as
      passing that you did not execute.
- [ ] No new dependency without prior approval (`09-forbidden.md`).
- [ ] No commented-out code, no dead code, no `TODO` without an owner's name.
- [ ] No AI attribution trailer in any commit message.
- [ ] A teammate who did not write this could explain it. If it needs you to explain
      it, simplify it.

## Backend additionally

- [ ] `uv run pytest` green
- [ ] `uv run ruff check .` and `uv run ruff format --check .` clean
- [ ] `uv run mypy src` clean
- [ ] If a model changed: a migration is needed — flagged in the report (slice 6 writes it)
- [ ] If progression is touched: an idempotency test proves double submission awards once
- [ ] No endpoint accepts an XP or currency amount from the client

## App additionally

- [ ] `flutter analyze` clean
- [ ] `flutter test` green
- [ ] Renders correctly with the backend **switched off**, via the stub client
- [ ] Every user-visible string is in both `app_ru.arb` and `app_en.arb`
- [ ] No hardcoded colours, spacings or font sizes — tokens only
- [ ] If reachable during a visit: works with the network disabled, and user actions
      go to the local outbox before any request is attempted

## Content additionally

- [ ] `uv run python tools/validate_content.py` passes
- [ ] `ru` and `en` present everywhere
- [ ] Every fact has a `source` URL that was actually opened
- [ ] Nothing invented; uncertainties flagged rather than filled in

## What "verified" means

There is exactly one acceptable meaning: you executed the command and read the output.

Not acceptable, and all of these have wasted a team's time before:

- "The tests should pass" — run them.
- "This is a trivial change so I did not test" — run them.
- "I fixed the failing test" where the fix was to weaken the assertion or add a skip.
- Reporting a Flutter check as passing when Flutter is not installed in the environment.
  Say plainly: "flutter analyze not run — SDK unavailable here; a human must run it."

Honest partial completion is useful to the team. A false green is not, because it is
discovered at the demo.
