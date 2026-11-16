# Story-first demo — current

The app opens with **At the museum / At home**. Start with a fresh browser profile
or use Choose where to play; a completed story can be replayed from the resting area.
No backend is needed for these chapters.

## At home

1. Choose At home and accept Vasily's invitation.
2. Look up in the embedded panorama and answer the ceiling question.
3. Find the glove directly on the painting (keyboard users can choose its area).
4. Match the picture fragments, then restore the mixed-up strips.
5. Answer the musician's question and make a little drawing or add a star.
6. Show the ending and discoveries. The drawing remains saved on this device.

## At the museum

Choose At the museum. The first chapter starts in **room 249**. It contains three
observation questions and a final ordering task. For a remote presentation, clearly
say you are simulating being in the room; this does not create a physical check-in.
Artwork facts still await human verification, as the app indicates.

## Show the continuity

Exit during a task. Continue is the strongest action on the resting screen. Open
Profile, change a name or visit the wardrobe, then return to the story. Switch
locations and show that each has its own checkpoint. Optional activities are under
More activities and have information buttons; do not tour them during the main demo.

Replay and double submission do not earn the same quest reward twice. Quiz rewards
sync after leaving the story; practice steps advance the story without XP.

---

# Historical demo notes and standalone activity demonstrations

# Demo script

The sprint demo *is* the grade. Keep this file current: it defines what must be clickable,
and anything not on this path is lower priority than it feels.

Rehearse against a **release build with the backend switched off** at least once before
each demo. The app must work from the stub client — a dead server has ruined demos before.

## Sprint 1 — target

1. Launch the app. Bottom navigation shows Home and Profile.
2. Home shows one card: the Hermitage.
3. Tap through to the Hermitage; one course is listed with duration and 0/N halls.
4. Open the course: the priming intro, then the hall list with progress.
5. Check into a hall virtually — progress and XP update instantly.
6. Check into a hall physically — answer the proof-of-presence question; a wrong answer is
   rejected with a friendly message, the right one awards more XP than a virtual visit.
7. Turn off the network mid-demo, check in again, show it still works and syncs on
   reconnect. **This is the most convincing thirty seconds of the demo — rehearse it.**
8. Profile shows Vasily, XP, coins, and halls visited.

## Sprint 2 — target

Activity engine with three types; post-visit review deck built from visited halls;
currency and the shop with three cat outfits.

## Sprint 3 — target

Yandex ID login; RU/EN switch live on screen; async Closest Year duel; weekly leaderboard.

## Sprint 4 — target

Territory duel *or* co-op paired visit (pick one); polish; iOS build.

## Presenting notes

- Say what is real and what is stubbed. Supervisors respect a clear boundary and will
  probe a vague one.
- The content is currently placeholder and marked unverified in the app — say so, and say
  which sprint real content lands in. Do not present placeholder facts as real.
- Have one person drive and one narrate. Two people fumbling a phone reads badly.

## Available now — Challenge Vasily (offline)

1. Start a release build without `ANFILADA_SERVER`, with the backend switched off.
2. Open Battles → Challenge Vasily → Challenge the cat under Dutch Golden Age.
3. Answer a year question or a detail question. Faster accurate answers earn more
   match points. Enlarge the painting: the quiz caption must stay hidden.
4. Let one timer expire: your answer scores zero; the correct answer and Vasily's
   answer appear. The next question waits for Next, so the presenter can explain it.
5. Finish the match and show the round-by-round review. Practice points are local;
   profile XP and coins do not increase.
6. Switch the profile language and repeat the entry screen in Russian/English.

Use this route for a one-device demo; use the LAN guide for real multiplayer.
Technical checks and limitations are recorded in `development-log.md`.

## Available now — Review plan (offline)

1. Visit a hall virtually or physically, then open Hermitage → Review what you saw.
2. Show the number of due cards and the full collection. Start the due session.
3. Guess a year correctly: feedback saves the card before Next is enabled. A missed
   card returns within the session and is scheduled again after 10 minutes.
4. Finish and return to the plan. Correct cards are due tomorrow; later successful
   recalls expand their intervals to 3, 7, 14 and 30 days.
5. Reload/restart the app and reopen Review. The cached collection and next due time
   remain available, even though the demo client's visit counter resets on reload.
6. Choose Practise all cards: the schedule stays unchanged. Switch RU/EN to check both
   interface languages.

Review records stay on this device and do not award XP or coins. See ADR 0007 for
the scheduling rules and storage boundary.

## Available now — Vasily's detective mission

1. Run without `ANFILADA_SERVER`. Home → Vasily's missions → Take the case.
2. Explain that Vasily's missing seal is a fictional game; artwork observations are
   based on the reproductions. There are no dates to memorise and no timer.
3. Tap the glove at the bottom right of the portrait. An incorrect tap invites another
   try. Show the hint or choose row 3, column 3 through the image-area selector.
4. Reload and reopen Missions: one clue and Continue investigating remain saved.
5. Continue to the shuffled reproduction. Move strip 1 down, then strip 2 down and
   check the picture. The restored image reveals the glasses symbol.
6. Continue to the musician and choose the violin. Collect the third symbol.
7. Read Vasily's note and enter glasses → glove → violin. The fictional reveal awards
   a local detective seal; return to the album and reload to show it stays unlocked.
8. Switch RU/EN in Profile. Museum mode names the course hall and warns when the
   existing hall data is unverified; it does not award a physical visit.

The complete mission ships offline. XP, coins and ordinary quest completions are
unchanged. Use Play again from the completed mission or its album page to repeat
the demo in the same browser. The checkpoint resets, but the earned seal stays in
the album; open it during another run to show that collection progress is retained.

## Available now — Vasily's night gallery

1. Home → Vasily's missions → Vasily's night gallery → Take the case.
2. Turn over two cards. Show an incorrect pair: both fragments remain visible
   until Try another pair, so there is time to compare them. A card cannot match
   itself. Matching pairs stay face up; there is no timer or penalty.
3. Find three pairs, then Collect the symbol. The whole painting and the moon clue
   appear. Reload to show the saved clue, then continue to four and six pairs.
4. Each new board shuffles. Use the hint to explain how to look at colours and
   shapes rather than memorising a quiz answer. All images ship in the app.
5. Open the secret box with moon → star → paw. The Night gallery star is a separate
   local trophy; the detective seal and its checkpoint remain unchanged.
6. Open the discovery album, reload, then Play again. The star remains earned.
   Profile → language switches the mission, card labels and trophy between RU/EN.

Only completed rounds are saved. Leaving during a round resets that board, while
collected clues and earned trophies persist. No backend or extra dependency is
required; XP, coins and museum check-ins are not awarded by this fictional game.

## Available now — Artist’s studio

1. Use the release stub build without the backend. Home → Artist’s studio starts
   with a framed moonlit still life, rather than an empty exercise screen.
2. Add flowers or a book. Drag it, change scale/rotation/colour and bring it forward.
   Undo once: the entire drag is one action. Arrow controls offer precise movement.
3. Open Light: change direction to move the shadows, switch warmth/intensity and
   choose another of five palettes. Try window/arch/plain backdrop, cloth and frames.
4. Open Brush, choose a pigment and width, and paint a highlight or signature.
   Clear strokes or undo without removing the arranged objects.
5. Open Inspiration: choose a creative brief and show its live checklist. Open
   a bundled museum reference. These are prompts, with no timer or art grade.
6. Save to gallery with a title. Reload, open My gallery, then Remix: edits create
   a new draft and do not change the original. Save another version to show both.
7. Use PNG export: the downloaded 1600×1200 painting includes the frame but excludes
   selection handles. Focus mode shows a clean fullscreen picture for presenting.
8. Try another starting scene or a blank canvas; Undo returns the previous picture.
   Delete a saved experiment and use the snackbar’s Undo to restore it.
9. Switch RU/EN in Profile and return. Drafts persist on this browser origin/device;
   they are local and award no XP/coins. Phone layout puts tools below the canvas.

Start from the same URL each time: different localhost ports have independent
browser storage. Native PNG sharing and real-device/iOS builds are not covered by
this demo. ADR 0009 records saving, migration and export boundaries.

## Available now — Capture the Hermitage

Home → Capture the Hermitage → scout the six interiors → Challenge Vasily.
Recognise the room, place a pin on the zoomable plan or select its name, and
confirm within 15 seconds. The fastest correct player captures it. In rounds
7–9 rooms can change hands; the final score counts rooms currently held.
Inspect the reveal and route recap, then start another expedition.

Training works with bundled, credited photographs and no backend. Duel a friend
uses the existing live server and room codes, with two signed-in accounts.
The optional official panorama link appears outside the timed guessing round.
This is a six-photo game; an embedded 360-degree tour is a separate follow-up.
See territory-demo.md for the full script and ADR 0010 for review boundaries.

## Available now — Hermitage 360°

Capture the Hermitage → Hermitage · 360° → Explore freely. Drag the panorama,
look up/down, zoom and enter Immersive view. Start an expedition, place six pins
on the plan, compare reveals and inspect the recap. It works without a backend.
The six official viewpoints ship only for this private educational project;
review rights before public redistribution. See panorama-demo.md and ADR 0011.
