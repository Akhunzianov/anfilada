# Try the coaching and reward changes

Work is on the local branch `slice/2-rewards-and-vasily`, based on the PR #15 work.
Nothing from this stage has been pushed or deployed.

## What to try

1. Open a fresh guest session and choose Museum/Home to open the corresponding
   adventure. The location screen uses its original layout, without an added greeting.
2. Choose the postcard case in Museum. Try different wrong answers: feedback explains
   the selected option. Open the hint, then Help me check my idea to reveal two
   additional reasoning steps. Solve normally to see the explanation. Help earns and
   spends nothing. Hints use ordinary text. The final picture remains hidden until
   the deduction is solved.
3. In Profile → Wardrobe, check the remaining coins for the cheapest unowned outfit.
   The wardrobe uses its original avatar and purchase/equip controls. The added
   fitting, enlarged companion card and purchase/equip reactions were removed at
   the user's request.
4. Prices are now 10 / 30 / 60 / 90 / 140 / 200 / 280 / 360 coins (bow, scarf, top hat,
   beret, detective, crown, astronaut, royal). Existing purchases remain owned and
   existing wallet entries are not rewritten.
5. In Profile, Your days with Vasily shows the week and today's completion bonus.
   A valid completed task counts as an active day. Three distinct days grant 30 XP
   and 8 coins; seven grant 70 XP and 20 coins, each once. Days need not be consecutive.
   Pending offline activity is shown separately from confirmed rewards.
6. Play offline and reopen the app. Pending work must remain queued. Synchronize in
   Profile when connected; repeated sync must not award the same bonus twice. Do not
   change a real user's clock/history to test milestones: the automated tests exercise
   different dates against isolated data.

## Run locally

For the offline demo, from `U:\anfilada-draft\app`:

```powershell
& U:\development\flutter\bin\flutter.bat build web --release --no-web-resources-cdn
Set-Location ..
python tools/preview_web.py --port 8100
```

Open `http://127.0.0.1:8100/`. If needed, create the temporary path without Cyrillic
using `subst U: C:\Users\Кирилл`. The project uses Flutter 3.47.7.

For server accounts, follow `docs/local-followups.md` and rebuild with
`--dart-define=ANFILADA_SERVER=http://127.0.0.1:8000`. Deploy backend and client together:
the calendar consumes the new `active_day_rewards` state field. No schema migration
is required for this stage; reward entries use the existing journal and ledger.

## Review

See ADR 0022. The reported "coin bug" had no reproduction steps from its reporter.
The bounded audit found two server purchase defects: false success for conflicting
keys and a concurrent-spending race. Both received failing regression tests before
their fixes. Further coin-bug investigation stopped at the user's request.

Pricing is a design proposal rather than a playtest finding. The added "more cat"
visual changes were removed; pre-existing Vasily appearances remain. Museum facts
and answer keys were not changed; existing content requiring human verification
keeps that status.
