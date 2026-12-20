# Running Anfilada as a Telegram Mini App

The Mini App is the ordinary web build opened inside Telegram. See ADR 0024 for what
the app does differently there and what it deliberately does not do.

[Recorded local check, 2026-12-19](defense/README.md#telegram-mini-app) · [Bridge event log](defense/telegram.jpg). A physical Telegram client remains unverified.

## 0. Look at it locally first

```bash
cd app && flutter build web --release --no-web-resources-cdn && cd ..
python3 tools/preview_web.py
```

Open `http://127.0.0.1:8099/telegram-preview`. It frames the app with fake, unsigned
launch data and plays Telegram's part: the header takes the colours the app sends,
the back button appears when the app asks for it and sends `back_button_pressed`
back, and every event is logged. Telegram's own script is still fetched from
telegram.org. This checks the app side only; it is not the real client.

## 1. Host the web build over HTTPS

Telegram only opens `https://` URLs with a valid certificate.

- Staging: run `tools/deploy_staging.sh` and put HTTPS ingress with a real hostname
  in front of `127.0.0.1:8080`.
- Quick demo without a server: `flutter build web --release` in `app/`, then serve
  `app/build/web` through any HTTPS tunnel. The build without `ANFILADA_SERVER` uses
  the built-in demo client and needs no backend.

## 2. Create the bot and the Mini App

The team bot already exists: **Анфилада**, [@anfilada_game_bot](https://t.me/anfilada_game_bot),
created on 2026-12-01. Its token stays in the owner's BotFather chat and never goes into
this repository. Mini App URL: not set yet (no HTTPS host). Continue from step 2 below.

In Telegram, talk to [@BotFather](https://t.me/BotFather):

1. `/newbot` — choose a name and a username ending in `bot`. Keep the token secret;
   the current app does not need it.
2. `/mybots` → the bot → **Bot Settings** → **Configure Mini App** → **Enable Mini
   App**, and enter the HTTPS URL from step 1. This adds the **Open** button on the
   bot's profile.
3. Optional: **Menu Button** → the same URL, so the button next to the message field
   opens the app.
4. Optional: `/newapp` to get a direct link `https://t.me/<bot>/<app>`.

## 3. Check it

Open the bot in Telegram on a phone and press **Open**. Expect:

- the app opens at full height and starts at "At the museum or at home?";
- Telegram's header matches the app background and changes with the theme switch;
- vertical drags on the map do not close the app;
- a pushed page shows Telegram's back button, which returns to the previous page.

In a desktop browser, open `https://<host>/#tgWebAppData=test` only to confirm the
Telegram script loads; without real signed data the app behaves as in a browser.
