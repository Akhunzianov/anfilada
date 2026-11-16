# Field-expedition demo

1. Use the ordinary server-free Flutter web build. Select **Museum**.
2. Choose **Little mysteries**, room **249**, a three-task visit, then **Lead the way**.
3. Open level 1. There is no painting preview. Read the observation instructions,
   use the put-phone-away action, return and answer the observation question.
   A wrong answer gives another hint and earns nothing. The correct answer completes
   the level.
4. The receipt shows 20 XP + 4 coins for a new task and the first daily bonus
   (30 XP + 6 coins), the first-discovery badge and Next task.
5. Back on the map, completed nodes are checked and open read-only discoveries.
   **I’m in another room / change route** lets Vasily make another plan. Choose room
   254 to see a different set and eventually the two-room explorer badge.
6. Play location → Home retains the main chapter. The map's **Today’s adventure**
   opens a separate rotating set of three tasks; switch back without losing progress.
7. Later home levels include a three-round Vasily battle, exhibition curation,
   colour mixing, acting, imagined dialogue and a room-colour scavenger hunt.
8. Profile shows level, wallet, calendar goals, active-day streak and badge conditions.
   The wardrobe has eight outfits; buy the scarf after the third new discovery
   (10 coins + 4 = 14 after two tasks; 18 after three; scarf costs 15), or save for later level-gated outfits.

For a live server build, use `docs/local-network-demo.md`. Museum task completions
are queued locally; open Profile after reconnecting to synchronize rewards. Review
screens never award again. Exhibition titles/choices are device-local.

Room guidance is based on sourced room numbers and a bundled floor plan, not GPS
or live closure data. For a desk demo, explain that correct observation answers unlock the level; the app does not prove physical
presence in the museum.

## Verification (2026-11-09)

- Flutter analyze: no issues; full suite: 231 tests passed.
- Backend: 90 tests passed; mypy: 50 source files clean; Ruff lint/format clean.
- Content: 23 tests passed; exported bundle matches sources. Content validation has
  no errors; 76 human-verification warnings remain, including previously authored
  material. These warnings are intentionally not suppressed.
- Web release built with bundled web resources. Browser walkthrough checked the
  museum planner, floor plan, phone-away task, reward receipt, checked map nodes,
  persistence after reload, profile badges, level-gated outfits and daily home battle.
- New responsive checks cover 320/390/1366 px, Russian/English, 1.5× text.

Museum question correction: all 14 museum levels now validate sourced observation
answers. Wrong answers offer detail hints without rewards. Old checklist checkpoints
do not auto-solve the question edition; existing wallet and purchases remain intact.
