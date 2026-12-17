# Guided adventure playtest

Use a fresh browser profile or a separate test account. Do not reset someone's saved
progress. This script is for a teammate who has not built these screens. Do not coach
them through the first attempt: note the point of hesitation, then help if needed.
For younger children, an accompanying adult remains responsible for the visit.

## Ten-minute laptop or phone test

Give only this goal: "Help Vasily put the caption back on his postcard."

1. Choose Home, find the five-clue postcard case and start it. Can the player explain
   the goal and what to do on the first painting without your explanation?
2. Tap a wrong detail deliberately. Ask for a hint, then a closer hint. Can the player
   recover? Did the UI reveal an answer before they requested help?
3. Finish the case. Ask what made the final caption fit and what was fictional in
   Vasily's story. Check that they noticed the collected clues and the ending.
4. Open Profile → My discoveries. Find one earned detail, open its whole artwork,
   then practise the puzzle. Do they understand that practice gives no rewards?
5. Return to Adventure. Check that practice did not advance or reset the case.

Repeat on a real phone with larger system text. Test light and dark appearance.
Record: task completed unaided / needed a hint / needed an explanation; confusing
word or control; device/viewport; first place the player hesitated. Do not collect
children's names, recordings or analytics for this assignment test.

## Museum walkthrough (requires a person on site)

1. From Museum, choose the postcard case. Confirm room numbers and painting labels
   against what is physically displayed; the bundled content is still unverified.
2. Follow the numbered museum signs using the highlighted destination on the plan.
   The app does not claim a walkable route or live closure information.
3. Use "I'm somewhere else". Report the actual room number or choose "I don't know".
   Check that partial answers and collected clues remain intact.
4. Simulate an unavailable room via "Room or painting unavailable". Choose an
   accessible alternative, solve a detour puzzle, close/reopen the browser, then
   resume the original visit. It must return to the same level and clues.
5. Complete the visit and save a postcard. Reopen it under My discoveries → Postcards.
6. Repeat with network off after the app has loaded. No task should need a server.

If an exhibit has moved or a question is ambiguous, stop using that task in the demo
until a human verifies and updates its source/room/answer. Do not mark verification
true merely because software tests pass.

## Acceptance criteria

- A fresh player can state the case goal and start the first task unaided.
- A wrong answer leads to useful optional help and no punishment.
- Room changes and detours never solve skipped tasks or lose the main checkpoint.
- The reveal connects the decisive evidence rather than only announcing success.
- A player can find the whole artwork and leave practice without losing their place.
- Buttons and feedback remain readable on phone and laptop with enlarged text.

## Current evidence

Automated widget tests exercise both complete case flows, detour/resume persistence,
wrong-answer hint progression, reward-free notebook practice, and responsive layouts.
A browser walkthrough is a developer inspection, not a child/teammate usability study.
No on-site or participant results are claimed until someone performs these tests.

### Developer walkthrough findings addressed

- The portrait task's title and prompt previously supplied the object being asked for.
  The museum question now asks where the glove appears, requiring visual inspection;
  its correct option index and reward identity are unchanged.
- The table task's instruction named the answer before asking the question. Its
  instruction now directs observation without identifying the toppled object.
- Unavailable-room recovery previously replaced planning. The saved detour overlay now
  returns to the original run and checkpoint, including after reloading local state.
- The notebook previously stopped at a crop. It now opens the original with a detail
  outline and a separate, explicitly reward-free practice screen.
- Rebuilding the preview could leave old assets in browser caches. The loopback preview
  helper sends no-store responses and disables offline-worker caching for previews.
- Museum re-entry previously always reopened the planner. It now resumes the selected
  visit; choosing a different route is an explicit action on the adventure map.

## Connected-case follow-up (prepared 9 November 2026)

Status: script ready; participant session **not run**. Use a consenting teammate
who has not used this version. For a child, have the accompanying adult arrange and
supervise the session. No screen recording or personal information is needed.

### Setup and observer rules

- Use a fresh browser profile or an unused test browser origin. Keep the tester's
  existing progress intact. Load the release preview with no backend running.
- Give this goal only: **“Help Vasily restore the caption on his postcard.”**
- Let the player choose Home and find the postcard mystery. Do not name buttons,
  point at targets or explain the case. If stuck for 30 seconds, ask “What are you
  looking for?” Record the answer before offering help.
- Note the player's words and actions, not guesses about their motivation. This
  is a test of the interface, not of the participant. They may stop at any point.

### A 12-minute session

| Moment | Give the player this prompt | Observe without coaching |
|---|---|---|
| Start | “Help Vasily restore his postcard.” | Can they find the case and explain its goal? |
| First painting | “What do you think you should do here?” | Do they inspect the artwork rather than hunt through menus? |
| After one clue | “What did you learn, and what will you check next?” | Does Vasily's connection make the next task meaningful? |
| Wrong answer | “Try your best guess. If it is wrong, use whatever help you need.” | Does the specific feedback lead them to compare a detail? |
| Leave and return | “Open Profile, then continue where you left off.” | Can they use the footer and resume the same unfinished task? |
| Finale | “What made that caption fit?” | Do they mention cup/lemon evidence and distinguish Vasily's fiction? |
| Souvenir | “Make a postcard you would keep.” | Can they personalise, save and find/download it without help? |
| Finish | “What was confusing? What would you remove?” | Record an exact quote and the screen where it occurred. |

A museum follow-up should additionally test finding rooms 249/254 and artwork
labels, and a simulated unavailable-room detour. A desk test cannot establish that
physical directions, exhibit placement or access are currently correct.

### Results sheet — leave blank until a real session

Participant: anonymous identifier only ____    Device ____    Language ____
Date ____    Home / museum ____    Consent to written notes confirmed ____

| Step | Completed without help? | Hesitation / wrong turn | Exact words | Help given |
|---|---|---|---|---|
| Find and start case | Not run | | | |
| Understand first task | Not run | | | |
| Explain clue connection | Not run | | | |
| Recover from wrong answer | Not run | | | |
| Leave and resume | Not run | | | |
| Explain finale | Not run | | | |
| Keep a postcard | Not run | | | |

Prioritise findings: P1 prevents completion; P2 needs coaching or causes a wrong
turn; P3 is cosmetic. For each finding, record the trigger, observed behaviour,
expected behaviour and smallest proposed fix. Repeat the failed step after fixing
it. Do not turn one participant's preference into a general audience claim.
