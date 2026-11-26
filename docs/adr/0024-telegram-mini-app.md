# ADR 0024 — The web build runs as a Telegram Mini App

- Status: proposed, implemented on `slice/1-telegram-mini-app`
- Date: 2026-11-26

## Decision

The existing Flutter web build is also the Telegram Mini App. There is no second
client, no Telegram-specific screens and no new package dependency. The bot only
opens the hosted web app; it does not run game logic.

`app/web/index.html` loads Telegram's `telegram-web-app.js` only when the address
carries Telegram launch parameters (or Telegram saved them for this tab). Ordinary
browsers never contact Telegram. Flutter starts after the script loads, fails or
five seconds pass, because the script must read the launch parameters before
Flutter rewrites the address.

`lib/telegram/` binds the app shell to the client through `dart:js_interop`:

- `ready`, `expand` and, from Bot API 7.7, disabled vertical swipes, so dragging the
  map, panoramas or drawings does not close the app;
- Telegram's header, background and bottom bar use the app's current background, and
  follow the saved light/dark preference instead of Telegram's theme;
- Telegram's back button is visible only when the router can pop and pops it.

A launch counts as Telegram only when `initData` is non-empty. Off the web, and in a
browser, `connectTelegram()` returns null and the app is unchanged.

## What this does not do

- **No Telegram sign-in.** Players are guests, as in any browser. Signing in with
  Telegram would mean validating `initData` with the bot token on the server and
  linking a Telegram user to an account. ADR 0021 states that no identity provider is
  added, so that needs its own ADR and the slice 2 owner.
- **No offline opening.** A Mini App is loaded from the network each time. Once
  loaded, stories run from bundled content as in the browser, but a phone without
  signal in the museum cannot open the Mini App. Native builds remain the
  in-museum client; Telegram is a home and pre-visit entry point.
- **No cross-device progress.** Story checkpoints stay in the Telegram webview's
  local storage, as in ADR 0013. Telegram's CloudStorage is not used.
- Start parameters (`startapp`) for friend puzzle links and Telegram's language are
  not read yet.

## Hosting changes

- `tools/staging-nginx.conf` replaces `X-Frame-Options: DENY` with
  `Content-Security-Policy: frame-ancestors https://web.telegram.org`. Telegram Web
  shows Mini Apps in a frame; every other site still cannot frame the app.
- `app/Dockerfile` builds with Flutter 3.50.0, matching `app/pubspec.yaml` and CI.
- Telegram requires a public HTTPS URL. The staging stack only binds a loopback
  port; the operator supplies HTTPS ingress, as ADR 0021 already states.

## References

- [Telegram Mini Apps](https://core.telegram.org/bots/webapps)
