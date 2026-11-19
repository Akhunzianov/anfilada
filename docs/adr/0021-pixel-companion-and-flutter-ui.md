# ADR 0021: Pixel resources, companion greetings and Flutter UI packages

Status: accepted, 2026-11-17.

The next demo improves the existing adventure rather than introducing another mode.
The user authorised the design work and the official standalone Material/Cupertino
dependencies. Reward rules, task answers and account storage remain unchanged.

## Resource artwork

XP, coins, trophies and streaks use four original 16-by-16 pixel drawings in
`app/lib/design/pixel_game_symbol.dart`. The source grids, palette and renderer are
separate from counters. Draw them directly with snapped shared pixel boundaries,
without a remote asset, new image package or icon-font substitution. Light and dark
themes have distinct outlines. Existing `GameIcon` aliases and unknown-icon fallback
remain supported. Resource labels carry semantics; decorative artwork does not
repeat the spoken label. The contact sheet is in `docs/images/pixel-resources.png`.

## Companion interaction

Only explicit `InteractiveVasily` placements respond to greeting: Profile, Vasily's
room and Play location. The decorative cat in tasks, dialogue and exported souvenirs
retains its previous behaviour. Greetings cycle through wave, purr and wink for a
finite time and restore the configured pose. They keep the equipped outfit, support
keyboard and screen reader activation, and respect reduced motion. Rapid greetings
replace the active reaction; disposal cancels timers. No greeting submits an event,
changes a checkpoint, unlocks a discovery or awards currency.

## Readability

Keep wallet, level, today's progress, pending sync and retry controls visible. Place
longer explanations and calendar goals behind a labelled disclosure. Show task XP
and coins immediately, with discoveries/achievements available on demand. On narrow
profiles, place the wallet before the companion and secondary destinations. Preserve
the language selector and existing routes. Text wraps instead of being ellipsized.

## Flutter migration

Flutter 3.50 deprecates the bundled Material/Cupertino design imports. Use the
official `material_ui` and `cupertino_ui` 1.0.0 packages and migrate imports throughout
the app and widget tests. A shared `appLocalizationDelegates` list supplies matching
design delegates: gen-l10n still emits legacy delegates in its convenience list.
Do not modify generated files, suppress deprecations or weaken analyzer settings.
The retained go_router 14 also detects only the legacy `MaterialApp` class. Builder
routes therefore explicitly create modern `MaterialPage`s through a small route
factory, preserving route keys/arguments and ordinary back navigation. Existing
custom transitions, shell routes and redirects retain their previous definitions.

CI pins Flutter 3.50.0 and checks the committed dependency lockfile. The pre-existing
local lockfile changes made after the user's SDK upgrade are retained. Most changed
Dart files have an import-only diff; feature changes are confined to the shared
resource/companion widgets and the profile/reward placements described above.

Migration reference: https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui

No new backend service, endpoint, schema, museum source or telemetry is introduced.
