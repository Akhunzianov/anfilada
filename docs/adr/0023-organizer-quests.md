# ADR 0023 — Organizer quests

Date: 2026-11-26. Status: implemented locally, pending review.

The first organizer cabinet lives in the existing Flutter application. It composes
1–12 existing catalogue tasks into an ordered Museum or Home quest, with a bilingual
title and introduction. No task authoring, uploads, dependency or new service is added.
Prerequisites must occur earlier in the same quest; duplicate, unknown and mixed-mode
tasks are rejected. Preview uses the same renderer without writing activity or rewards.

Access is granted to existing account UUIDs through `ANFILADA_ORGANIZER_USER_IDS`.
An unverified email is never sufficient for this permission. Every draft mutation,
publication and result request checks both organizer access and ownership on the server.
Participants use existing accounts. Ordinary guest stories remain available.

Drafts have optimistic revision checks. Publication locks the draft and freezes its
text, task order and catalogue in an immutable release. Publishing an unchanged revision
returns its existing opaque code. Editing creates a later revision; older codes continue
to open their original release. Task assets are those shipped with the app; client and
server must be updated together when adding new task types or assets.

Invitation codes contain 128 random bits. They contain no identity, token, answers or
task parameters. Sharing is manual. An authenticated participant redeems a code to
download a snapshot. No organizer data or participant list is exposed by invitations.
The owner sees aggregate joined/started/finished counts for each release. Started means
at least one accepted task outcome, rather than merely opening a screen.

Downloads and checkpoints are partitioned by account on the device. Task play uses
bundled assets and the downloaded snapshot, without network calls. Each solved task
adds a persistent event before Next becomes available. Closing/restarting retains the
checkpoint and outbox. Downloads and manual synchronization happen in the quest hub.
Pending outcomes survive failed or rejected synchronization; the hub reports failure
instead of silently treating them as confirmed. The existing 31-day event window applies.

The server serializes enrollment progress through the participant's account row,
checks task order and validates answers against the frozen catalogue. Valid outcomes
reuse the existing append-only adventure ledger. Reusing tasks across custom quests
does not grant another first-completion award. Calendar rules remain unchanged.
There is no organizer-controlled XP or price field and no extra completion reward.

Migration `0003` adds drafts, releases and enrollments. Its downgrade removes those
three tables; do not downgrade a database containing organizer work without a backup.

This version deliberately has no public quest directory, registration invitations by
email, custom question editor, photo upload, individual student dashboard or guest
enrollment. Revoke organizer access by removing the account UUID and restarting the
server. Existing published invitations remain usable; invitation revocation is a
separate follow-up rather than an implicit side effect of editing a draft.
