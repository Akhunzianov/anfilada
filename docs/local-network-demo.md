# Running the game on the local network

For battles, two players need the same server. A laptop runs it; phones (or browser
windows) on the same Wi-Fi play against each other. No internet or hosting is needed.

## 1. Start the game server

```bash
cd backend
uv run python run_local.py
```

This creates `backend/local.db` (SQLite), seeds it from `content/`, and serves the API on
port 8000. It prints the laptop's address, e.g. `http://192.168.1.20:8000`. After a change
to the server's models, delete `backend/local.db` and start again.

## 2. Build and serve the app

```bash
cd app
flutter build web --release --dart-define=ANFILADA_SERVER=auto
cd build/web && python3 -m http.server 8089 --bind 0.0.0.0
```

`auto` makes the app talk to the machine it was loaded from, on port 8000, so the same
build works from any device.

## 3. Play

- On each phone, open `http://<laptop address>:8089`, create an account, and play.
- Two players on one laptop: open `http://127.0.0.1:8089` in one window and
  `http://localhost:8089` in another. They count as different sites, so each keeps its
  own sign-in.
- Battles tab → **Live battle** or **Take turns** → read the six-letter code to your
  friend → they enter it under "Got a code from a friend?".

The address `run_local.py` prints may belong to a VPN; if phones cannot connect, use the
laptop's Wi-Fi address (`ip addr` on Linux, `ipconfig` on Windows), and make sure the
firewall allows ports 8000 and 8089.

## Without a server

A build without `ANFILADA_SERVER` runs on the built-in demo client: no sign-in, quests and
check-ins work offline, and battles explain that they need the server. This is the safe
build for a demo where the network is uncertain.
