# Pixel companion demo

Branch: `slice/1-pixel-companion-polish`. Date: 2026-11-17.

## Try it

Use Flutter 3.50.0 or newer. From `app/`, run `flutter pub get`,
`flutter gen-l10n`, `dart run build_runner build`, then
`flutter run -d web-server --web-port 8099`. No backend or account is required.

1. Choose Home, then open Profile using the footer. The wallet, explorer level and
   today's progress appear first on a phone. XP, coins, trophies and the active-day
   flame use the new hand-drawn pixel illustrations.
2. Expand **How rewards work / Как получать награды** for the explanation, next
   outfit and calendar goals. Collapse it again: the wallet and today's goal stay
   visible. Pending events and retry controls are never hidden in the disclosure.
3. Greet Vasily in Profile, Play location or his room. Successive taps produce a
   wave, a contented purr and a wink. The outfit stays on and the reaction finishes
   on its own. Keyboard users can focus the cat and activate it with Enter/Space.
4. Change appearance and language. With reduced motion enabled, the greeting uses a
   static pose and a translated caption. Normal tasks keep their decorative cat.
5. Complete a new adventure task. XP/coins remain immediately visible. If the task
   earns discoveries, collections, badges or calendar bonuses, expand **Discoveries
   and achievements / Новые находки и достижения** to inspect them.

## Artwork and maintenance

![Original pixel resources in light and dark themes](images/pixel-resources.png)

The editable sprite grids and palettes live in
`app/lib/design/pixel_game_symbol.dart`, separately from `GameIcon`/`GameStat` and
`GameReward`. These original code-native drawings need no external image service or
new runtime graphics dependency. The sheet shows 20, 32, 64 and 96 pixel rendering.
Vasily's touch poses are additions to the existing 64-pixel character renderer;
`InteractiveVasily` owns their interaction lifetime. They are not click rewards.

The Material/Cupertino migration follows ADR 0021. CI pins Flutter 3.50.0; changing
the SDK should be reviewed together with analyzer output and the dependency lockfile.
App/test wrappers must use `appLocalizationDelegates`, not the legacy design
delegates in the generated `AppL10n.localizationsDelegates` convenience list.

## Review focus and boundaries

- Shared changes: app-wide import migration, `app.dart` localisation wiring,
  design widgets, RU/EN keys, pubspec/lockfile, app CI and README SDK instructions.
- Functional placements: profile and adventure reward panels, Play location,
  and Vasily's collection room. No task content or server reward changes.
- Check 320px/large text, light/dark contrast, disclosure reachability, keyboard
  activation and reduced motion. Tests explicitly check that greetings at all three
  placements leave progress, pending events, XP and coins unchanged.
- Backend concurrency/actual PostgreSQL test coverage, adventure event batching,
  account migration, leaderboards and security automation remain separate tasks.
- No public deployment or merge is authorised by this PR. Stop after its report.

## Verification

- Flutter 3.50.0: analyzer clean, all 315 Flutter tests passed, 227 Dart files
  pass formatting. Thirty-two tests were added for artwork, interactions,
  real placements and profile/reward disclosure and large text.
- Test-first checks caught the missing resource renderer, interaction API and
  disclosure controls. The full migration run caught Russian wrappers using
  legacy generated UI delegates; those now use the same delegates as the app.
  A navigation regression also caught go_router's legacy app detection; explicit
  modern Material pages preserve route data and ordinary back navigation.
- All 33 Python content tests passed in UTF-8 mode; the bundle is fresh. Content
  validation reports zero errors and 104 existing editorial warnings.
- Backend and bundled gameplay content are unchanged. No new server-test or real
  PostgreSQL validation is claimed for this UI change.
- Release web build and its Wasm dry run succeeded. Interactive browser inspection
  was not completed: computer-use was stopped at the user's request. The artwork
  sheet was visually inspected; responsive screens and actions use widget tests.
