# Territory duel — implementation checkpoint

Branch: `slice/5-museum-geoguessr`, based on integrated main `1238ea2`.

The six user-approved, openly licensed Commons photos are bundled for offline play.
Credits and source links are in `content/territory/README.md`.

## Demo

1. Home → Capture the Hermitage. Scout the six interiors before the game.
2. Challenge Vasily → start training. Pick a room on the zoomable plan or by name,
   then confirm the pin. Blue rooms are yours; orange rooms belong to the rival.
3. Read the reveal, locate the highlighted room and continue. In rounds 7–9, already
   visited rooms can be reclaimed. The score counts rooms currently held.
4. Finish, inspect the route review, and start another expedition.
5. On a server build, choose Duel a friend. Share the room code; the other signed-in
   player enters it under Battles. Both clients see the same interior and results.
6. Reconnect during a match or reopen the finished battle: the server retains
   ownership and the final result. Offline training awards no XP or coins.

## Boundaries for the demo

- Offline training works without the backend and awards no XP/coins.
- Live play needs two signed-in users and the existing game server. It uses
  server-received answer times and restores ownership when reconnecting.
- Panorama buttons are optional network actions, outside the timed round. On web
  they open the official tour; on other platforms they copy its direct link.
- This is a six-photo recognition/capture game, not a new course or a 360-degree
  panorama renderer. The plan/content still await human verification.
- The existing live room runner supports one application process. Multi-worker
  coordination and persistence of unfinished offline training are outside this PR.
