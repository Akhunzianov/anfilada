# 02 — Slices and ownership

The project is divided into six vertical slices, one per team member. Each slice spans
both app and backend so that no member is blocked waiting on another, and so that every
member has code they personally own and can defend to a supervisor.

**You will be told which slice you are working in. Edit only the paths that slice owns.**

## The slices

### Slice 1 — Design system, app shell, navigation
Owns the foundation every other app-side slice consumes.
```
app/lib/design/**
app/lib/core/router.dart
app/lib/main.dart
app/lib/app.dart
```
Changes here affect everyone. Additive changes to `design/` are fine; changing the
signature of an existing shared widget requires flagging it in your report.

### Slice 2 — Auth, profile, XP and currency ledger
```
backend/src/anfilada/api/routes/auth.py
backend/src/anfilada/api/routes/profile.py
backend/src/anfilada/models/user.py
backend/src/anfilada/models/ledger.py
backend/src/anfilada/services/ledger.py
backend/src/anfilada/core/security.py
app/lib/features/auth/**
app/lib/features/profile/**
```

### Slice 3 — Visit engine: courses, routes, check-in, virtual visit, offline sync
```
backend/src/anfilada/api/routes/courses.py
backend/src/anfilada/api/routes/visits.py
backend/src/anfilada/models/content.py
backend/src/anfilada/models/visit.py
backend/src/anfilada/services/visit.py
app/lib/features/visit/**
app/lib/core/sync/**
app/lib/core/storage/**
```

### Slice 4 — Activity engine, the four renderers, spaced-repetition deck
```
backend/src/anfilada/api/routes/activities.py
backend/src/anfilada/models/activity.py
backend/src/anfilada/services/srs.py
app/lib/features/activities/**
app/lib/features/review/**
```

### Slice 5 — Duels, leaderboards, leagues, push
```
backend/src/anfilada/api/routes/duels.py
backend/src/anfilada/api/routes/leaderboard.py
backend/src/anfilada/models/duel.py
backend/src/anfilada/services/duel.py
backend/src/anfilada/services/leaderboard.py
app/lib/features/duels/**
app/lib/features/leaderboard/**
```

### Slice 6 — Content pipeline, schema, Hermitage ingest, i18n validation, CI/CD
```
content/**
tools/**
.github/workflows/**
docker-compose.yml
backend/migrations/**
app/lib/l10n/**
```

## Shared files — flag, do not silently edit

These are touched by many slices and are where merge pain comes from. If your task
requires a change here, make the change **minimal and additive**, and say so explicitly
in your report so the human upstreaming it knows to look:

```
backend/src/anfilada/main.py          (router registration)
backend/src/anfilada/core/config.py   (settings)
backend/src/anfilada/db/base.py       (model registry)
backend/pyproject.toml                (dependencies — needs approval, see 09-forbidden.md)
app/pubspec.yaml                      (dependencies — needs approval)
app/lib/core/api_client.dart          (endpoint methods)
app/lib/l10n/*.arb                    (add keys; never reword another slice's key)
```

## Rules

1. **Do not edit another slice's files.** If you need a change there, report it as a
   dependency: name the file, the change needed, and why. A human will route it.
2. **Do not read-and-copy another slice's code** to avoid depending on it. Duplication
   across slices is worse than a one-sprint dependency.
3. **Migrations are slice 6's, but the model is yours.** Write the SQLAlchemy model in
   your slice; note in your report that a migration is needed. Do not hand-write Alembic
   revisions unless you are slice 6.
4. **Translation keys are namespaced by slice** to avoid collisions: `visit.*`,
   `activity.*`, `duel.*`, `profile.*`, `auth.*`, `shop.*`, `common.*`. Only slice 1
   may add `common.*`.
5. The `CODEOWNERS` file in the clean repo mirrors this table. Keep them consistent; if
   you change one, flag the other.
