# Running the game on the local network

Two human players need the same game server. A laptop can run it for two phones or browser windows on the same Wi-Fi. You can also play against Vasily offline.

## 1. Start the game server

The API uses Redis for authentication rate limits. If Redis is not already running on port 6379, start the Compose service from the repository root.

```bash
docker compose up -d redis
cd backend
uv run python run_local.py
```

This creates `backend/local.db` (SQLite), seeds it from `content/`, and serves the API on
port 8000. It prints the laptop's address, e.g. `http://192.168.1.20:8000`. Keep the database across restarts. The launcher applies Alembic migrations including `0004` for guest players. For an older database without Alembic, see [database setup](database-ci.md).

## 2. Build and serve the app

```bash
cd app
flutter build web --release --dart-define=ANFILADA_SERVER=auto
cd build/web && python3 -m http.server 8089 --bind 0.0.0.0
```

`auto` makes the app talk to the machine it was loaded from, on port 8000, so the same
build works from any device.

## 3. Play

- On each phone, open `http://<laptop address>:8089`, choose a play location, and tap **Battles** in the footer. The app restores the session or creates a guest automatically as soon as the server is reachable. No registration is needed.
- Two players on one laptop: open `http://127.0.0.1:8089` in one window and
  `http://localhost:8089` in another. They count as different sites, so each keeps its
  own guest identity.
- The host selects **Medley** (mixed quiz), **Art detective** (match a detail to a painting), **Restore** (fit the missing painting tile), **Flash** (remember the painting in three seconds and identify a detail), **Time split** (before or after a date), or **Year hunt** (guess on the timeline).
- The host selects **Live battle** or **Take turns**, confirms the theme and shares the six-character code. The other player enters it in **Battles** under "Got a code from a friend?". The host sets the format for both players.
- For a short live demo, use **Art detective**. Join when both screens are ready. Each player taps one of three paintings. Show the revealed picture and both scores after the round.
- At the final score, one player taps **Rematch**. The other taps **Accept rematch**. Both players enter a fresh game with the same theme and format, with scores reset and no new code to type. Until the other player accepts, the sender can withdraw the invitation. In a turn-based battle, reopen the result from the battle list to pick up a pending invitation.

The address `run_local.py` prints may belong to a VPN; if phones cannot connect, use the
laptop's Wi-Fi address (`ip addr` on Linux, `ipconfig` on Windows), and make sure the
firewall allows ports 8000 and 8089.

## Keep a guest game

The app starts locally. While it is open, it syncs adventure answers, visits, quests and practice scores after local changes, on reconnect and on resume. If Wi-Fi comes back before the API does, failed exchanges retry with increasing delays up to one minute. Successful sync leaves no polling timer.

The server assigns a player UUID. The app saves a separate random 32-byte guest credential before contacting `POST /auth/guest`, so retrying after a lost response resumes the same player. The server stores its hash and issues session tokens for normal requests. Registration retires the guest credential and replaces the sessions. Use HTTPS for deployed builds.

Use **Profile → Create account** on the same device to add an email, password and name. The player keeps the same server ID, battle history, rewards and local saves. An email already in use leaves the guest unchanged. Signing into an existing account switches players and does not merge them.

The guest credential persists on native apps, HTTPS and loopback web previews. A plain HTTP site on a LAN has temporary sessions only. Use HTTPS or loopback for a restart demo. Clearing site data or uninstalling the app can remove guest access and device-only saves. Registration preserves local checkpoints and drawings on this device.

On first connection the app submits saved answers and original event IDs for verification. The server calculates rewards and checks wardrobe purchases. Older saves can lack proof of a visit, and the server accepts adventure events up to 31 days old. Unverified rewards cannot be credited. Rejected adventure completions stay on the local map and appear in the profile sync issues list.

## Without a server

A build without `ANFILADA_SERVER` uses the built-in demo client. Choose any of the six games and tap **Challenge Vasily**. Practice scores stay in the match. Two-player games and joining by code require the server build.
