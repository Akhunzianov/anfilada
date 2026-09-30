# 04 — Flutter conventions (Dart)

**Context you must respect: this team knows Python well and Flutter barely.** Dart code
here is deliberately conservative. Someone who learned Flutter three weeks ago has to
read, modify and defend your code in front of a supervisor. Boring and obvious beats
short and clever, every time.

## Stack

- **State**: Riverpod (`flutter_riverpod` + `riverpod_annotation`). Nothing else.
- **Routing**: `go_router`, all routes declared in `core/router.dart` (slice 1 owns it).
- **Local DB**: Drift. All schema in `core/storage/`.
- **HTTP**: `dio` through `core/api_client.dart`. Features never construct their own client.
- **i18n**: `flutter_localizations` + ARB files in `lib/l10n/`.

Explicitly not used: Bloc, GetX, `setState` for anything beyond local widget animation
state, `build_runner` codegen beyond Riverpod and Drift, custom `RenderObject`s,
custom `CustomPainter` before Sprint 4.

## Structure of a feature

```
features/<name>/
├── data/          repositories; talks to api_client and Drift
├── domain/        plain immutable Dart models, no framework imports
├── application/   Riverpod providers / notifiers — all the logic
└── presentation/  widgets and screens — layout only
```

`presentation/` contains no business logic and no direct repository calls. A widget reads
a provider and renders it. If a widget file contains an `if` about business rules, the
rule belongs in `application/`.

## Rules

- **No `dynamic`.** No `!` null assertion unless the non-null-ness is provable one line
  above. Prefer pattern matching or an early return.
- **Domain models are immutable** with `copyWith`. Use `freezed` only where it already
  is used; do not introduce it into a feature that does not have it.
- **Every string the user can see comes from ARB.** A hardcoded Russian or English
  string in a widget is a review rejection. Keys are namespaced by slice
  (`visit.startCourse`, `duel.waitingForOpponent`).
- **No colour, font size, or spacing literals in features.** Use
  `design/tokens.dart` (`AppSpacing.md`, `AppColors.surface`). If a token is missing,
  ask slice 1 to add it rather than inlining `16.0`.
- Widgets are small. A `build` method over ~60 lines should be split into private
  widget classes (not helper methods returning `Widget` — private classes get const
  constructors and rebuild better, and are easier for a newcomer to reason about).
- `const` constructors wherever possible.

## Offline is a hard requirement

The user is inside a building with metre-thick walls and no usable signal. Therefore:

- **Any screen reachable during a museum visit must render from Drift, not from HTTP.**
  Course content is downloaded when the user starts a course and stored locally.
- User actions during a visit (check-ins, answers) are **written to a local outbox
  table with a locally generated idempotency key (UUID v4)**, then flushed by
  `core/sync/`. The UI updates from the local write immediately and never waits on
  the network.
- Never show a loading spinner that depends on connectivity on an in-visit screen.
- Never let a failed request lose a user action. If it is not in the outbox, it did
  not happen.
- Treat "connected" as unknown at all times. Do not branch on a connectivity plugin to
  decide whether to record an action locally — always record locally, always sync later.

## Testing

- Widget tests for each screen's key states: loading, empty, populated, error.
- Unit tests for notifiers in `application/`.
- `flutter analyze` must be clean, no ignored lints without a one-line reason comment.
- Golden tests are not required. Do not add them; they are maintenance load the team
  cannot absorb this semester.

## Demo-readiness

Every feature must render sensibly with **no backend running**, using the fixtures in
`core/api_client_stub.dart`. This is not optional politeness — the app is the graded
demo, and the demo has failed before because a backend was down. If your feature
crashes or shows a bare error screen when the server is unreachable, it is not done.
