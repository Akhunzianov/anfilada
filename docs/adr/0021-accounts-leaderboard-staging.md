# ADR 0021 — Revocable accounts, Redis rankings and a reproducible staging stack

- Status: implemented locally, pending human review
- Date: 2026-11-19

## Sessions and recovery

Every newly issued access/refresh pair references an `account_session`. Only a SHA-256
digest of the refresh JWT is stored. Refresh uses a conditional database update, so
only one request can consume a given token. The session has a fixed maximum lifetime;
refresh does not extend it. HTTP authentication and live-battle handshakes check that
the session is still active. Logout revokes one session; logout-all and password reset
revoke every session for that user. An already connected live battle is not forcibly
disconnected; reconnecting requires an active session.

The additive migration leaves users and the append-only reward ledger untouched.
Previously issued tokens do not identify a session and require signing in again.
The client deletes old plaintext credentials instead of silently migrating them.
Native credentials use `flutter_secure_storage`; its web implementation uses browser
WebCrypto and requires HTTPS or localhost. This does not protect bearer tokens from
JavaScript running on the same origin: preventing XSS remains necessary. No remote
voice, analytics or identity provider is added.

Recovery codes contain 256 random bits, expire after twenty minutes and are stored
only as digests. A successful reset consumes all outstanding codes and revokes all
sessions. The SMTP message contains both Russian and English instructions. Production
operators must configure an SMTP account; no delivery service or account is created
by this work. The request response does not reveal whether an email exists.

Redis limits POST `/auth/*` requests to twenty per connecting IP per minute. The
counter and expiry are atomic. Redis failure returns 503 instead of bypassing the
limit. The test environment disables the middleware; explicit Redis integration tests
exercise the limiter. An external proxy must preserve a trustworthy client address;
the provided single-proxy stack overwrites client forwarding headers. If another proxy
is placed in front, its address is shared by users until the operator configures a
trusted proxy chain. Never trust arbitrary public `X-Forwarded-For` headers.

## Rankings

Scores are sums of XP ledger entries, including corrections, with zero-XP users
included. Redis sorted sets determine order and rank; equal scores use reverse UUID
lexicographic order. Responses expose display names, XP and positions, never emails.
There is no leaderboard table in PostgreSQL and no balance supplied by the client.

A sorted-set snapshot is addressed by a hash of the authoritative scores and expires
after sixty seconds. Every request first reads the ledger totals, so a changed score
uses a different snapshot immediately. Cache loss rebuilds from the ledger; Redis
unavailability produces 503. This intentionally scans all users for a small semester
project. A larger deployment would need a separately reviewed incremental design.

The screen opens from Profile's optional activities. It renders a device-cached result
without fetching; Refresh is explicit. Museum task paths acquire no network calls.

## Guest transfer and sync

Guest transfer is explicit and binds the device's guest data to one account. Existing
account story checkpoints win conflicts. Practice results merge by maximum score.
Adventure events and outboxes retain their original idempotency keys and go through
the normal server validators; XP, coins, wardrobe ownership and wallet estimates are
never copied. Guest source data remains available for retry after a failed local write.
Story checkpoints and drawings remain device-local, as in ADR 0013; this does not add
cross-device story synchronisation.

Visit batches contain at most 200 events; practice/adventure batches at most 100.
Each answered batch is persisted before the next upload. Rejected events are retained
locally for inspection and removed from automatic retries. Offline and unanswered
events remain queued. New events recorded during an upload retain their own keys.

## Staging

The prepared compose stack contains the website, API, PostgreSQL and Redis. Only the
web proxy binds a loopback port; an operator supplies HTTPS ingress and a real hostname.
The web app uses its own origin under `/api`, including WebSocket paths. The deployment
script builds, migrates, seeds and waits for readiness. It does not fetch or push Git.

`/health` is liveness; `/ready` checks the current session table and Redis. A monitor
checks the web bootstrap and readiness, exiting nonzero for a scheduler to alert.
PostgreSQL custom-format archives have checksum files. Restore verification creates
a fresh UUID-named database, checks its schema/version and counts rows, then removes
only that disposable database. Backup retention, encryption, off-machine storage,
HTTPS certificates and the recipient of monitoring alerts remain operator choices.

No external deployment, GitHub publication or new SaaS connection is authorised.

## References

- [Secure-storage platform behavior](https://pub.dev/packages/flutter_secure_storage)
- [Redis pipeline transactions](https://redis.io/docs/latest/develop/clients/redis-py/transpipe/)
