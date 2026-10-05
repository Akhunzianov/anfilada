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
