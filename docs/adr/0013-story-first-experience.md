# ADR 0013 — Two guided stories as the main experience

- Status: accepted by product direction, implementation on `slice/1-story-first`
- Date: 2026-11-04

## Decision

Every fresh launch asks whether the player is in the museum or at home. Selecting
one enters that story immediately at its saved checkpoint. No name, account,
course selection or activity catalogue is required to begin.

The story player embeds concrete tasks. It owns narration, progress, feedback,
continuation and exit. The previous 13-step tour of feature menus is removed.
The two locations keep independent progress. Opening a task is never completion.

Exiting opens a small resting area with a prominent Continue action, profile,
location change and a secondary disclosure for standalone activities. Optional
activities have information sheets. Their shared outer frame and the profile
provide an explicit return to the story.

Museum chapter one uses existing observation quests in room 249 and a final
ordering task. Home chapter one uses an embedded panorama, a hotspot task,
matching fragments, strip restoration, an image quest and a small drawing.
Content is authored in `content/stories/adventures.json` and exported through the
existing bundle tool. Museum facts still come from the referenced existing content;
fictional Vasily narration is labelled as fiction. Verification flags are unchanged.

## Progress and accounts

Story checkpoints, wrong attempts, matching/ordering state and drawings are saved
locally in SharedPreferences, partitioned by content version, owner and location.
Writes finish before the player advances. A failed write leaves the task available
for retry. A user switch cannot publish the previous owner's in-flight checkpoint.
Checkpoints do not currently synchronise between devices, nor migrate from guest
to signed-in accounts. Existing supported achievement sync remains separate.

Correct ordinary quiz answers use the existing quest outbox. It is persisted before
acknowledgement, and flushed in the resting/profile area. The server or local demo
client retains reward authority and once-per-quest behaviour. Memory, restoration,
drawing, hotspot and ordering practice do not award profile XP or coins.
Choosing museum mode never grants a physical hall check-in.

Server builds allow guest play through a separately stored local client. Sign-in
is an optional profile action for server features. Guest data remains separate from
account data. Active story screens use bundled content and a cached mascot outfit;
they do not request a profile or wait for a server response.

## Design

Use a bounded two-column composition on notebooks and a stacked composition on
phones. Remove the tab bar from the primary journey. Use a warm paper background,
simple cards and large contextual actions. Vasily has a new illustrated identity,
consistent outfit variants and a celebrating expression. Asset provenance is in
`app/assets/vasily/PROVENANCE.md`.

This supersedes earlier navigation/sprint plans that require users to explore a
feature hub, and the old journey's name-first onboarding. Standalone modes remain
available for deliberate exploration. Broader chapters and new activity types can
be added after these first two complete stories are stable.
