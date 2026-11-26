# Organizer cabinet — first version

All work is local on `slice/2-rewards-and-vasily`; nothing was pushed or deployed.

## Try the prepared local demo

Open <http://127.0.0.1:8100/> after the server-connected build completes.
In Profile, sign in using the existing email/password screen:

| Local test account | Password |
| --- | --- |
| `organizer@example.org` | `Local-demo-2026!` |
| `player@example.org` | `Local-demo-2026!` |

These accounts exist only in the isolated `app/build/organizer-demo.db` fixture.
The loopback API runs on port 8001 in test mode. It is not a deployment configuration.
The test fixture disables the Redis-dependent authentication rate limiter through
the existing test environment; ordinary dev/prod authentication still requires Redis.

1. Open **Profile → Organizer quests** and choose **Load my drafts**.
2. Create a quest. Enter its title and introduction in Russian and English. Choose
   Museum/Home and add existing tasks. The up arrow changes their order; remove
   discards a selection. Up to 12 tasks are supported. Required case clues must come
   earlier in the same quest. Start with the independent Museum task Breakfast
   detective for a short test.
3. Preview it. Answers, checkpoints and rewards from preview are not saved.
4. Save the draft or publish it. Copy the generated invitation code. Reopening a
   saved draft allows editing; previously published versions retain their content.
5. Sign out and sign in as the player, or use a separate browser profile. Open
   Organizer quests, paste the code and choose **Join and download** before the visit.
6. Open the downloaded quest, play, close it and reopen it while offline. Answers
   and the current task remain on the device. Next appears after a correct solution.
7. When connected, return to the quest list and press the sync icon beside the
   downloaded quest. Retry safely if connection fails. Rejected outcomes remain queued.
8. As organizer, load/open the saved draft and choose **Results by version**.
   The live API smoke check has already created one short sample quest and one
   finished player enrollment in the isolated fixture.

## Run with your own development account

Apply the migrations, then get your existing account UUID from authenticated
`GET /profile`. Configure the backend and restart it:

```dotenv
ANFILADA_ORGANIZER_USER_IDS=["YOUR-ACCOUNT-UUID"]
```

Use the normal backend setup in README, including Redis for dev/prod authentication.
From `backend`, run `uv run python -m anfilada.db.migrate`, then start the API.
Build the app with your server address, for example:

```powershell
Set-Location U:\anfilada-draft\app
& U:\development\flutter\bin\flutter.bat build web --release --no-web-resources-cdn --dart-define=ANFILADA_SERVER=http://127.0.0.1:8001
Set-Location ..
python tools/preview_web.py --port 8100
```

For this session only, ignored helpers `app/build/run_organizer_demo.py` and
`app/build/check_organizer_demo.py` prepare/start and exercise the isolated fixture.
They are not required for a normal checkout. The normal setup uses your own accounts
and development database. Default builds without `ANFILADA_SERVER` retain ordinary
offline guest play; server-backed organizer operations require a server account.

See ADR 0023 for authorization, immutable releases, offline synchronization and limits.
