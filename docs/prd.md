> Navigation and onboarding update (2026-11-04): the current story-first implementation is defined in [ADR 0013](adr/0013-story-first-experience.md). Earlier journey/menu requirements below need reconciliation with that decision.

# Anfilada — Product Requirements

- Status: draft for team review
- Date: 2026-10-15
- Owner: the team collectively; disputes resolve to the technical lead

This document says what we are building and why, and — equally important — what we are
*not* building. It is the reference for deciding whether a proposed feature belongs.
When this document and an ADR disagree, the ADR wins on *how* and this document wins on
*what*. When this document and the code disagree, the code is the bug or this document is
stale; say which.

An *anfilada* is the enfilade: a line of rooms whose doorways align so that you see
through the whole sequence at once. It is how the Winter Palace is laid out, and it is
what the product does to a museum visit — turns a sequence of rooms into one legible
route.

---

## 1. The problem

A child in a large museum is bored within twenty minutes. The Hermitage has roughly 350
rooms open to the public; a six-year-old has an attention span of about fifteen minutes and
cannot read the wall labels, and a ten-year-old can read them but has no reason to. The
adult who brought them spends the visit managing rather than looking. Everyone leaves
early, and the child's conclusion is that museums are a place where you are told not to
touch things.

The museum's own provision — audio guides, excursions — is built for adults who already
want to be there. It addresses orientation, not engagement, and certainly not retention:
a fact learned in front of a painting is gone before the cloakroom.

Three gaps follow:

1. **No reason to look.** Nothing gives a child a task that makes the room worth examining.
2. **No route.** Nobody has a principled way to choose 8 rooms out of 350, at a length a
   child can actually sustain.
3. **No retention.** Nothing converts the visit into something the child still has a week
   later.

There is also a structural constraint that shapes everything: **inside the museum there is
no usable signal**, and there is no indoor positioning we can afford. Any design that
assumes connectivity or location is dead on arrival.

## 2. The product

A mobile app that turns museum visiting into a game for children — roughly *an RPG crossed
with Duolingo*. The child follows a themed route through a handful of halls, solves playful
looking-tasks in each room ("find the painting where someone left a crab on the table —
what fell over next to it?"), unlocks a true story about the work as a reward, and
afterwards revisits the material on a spaced-repetition schedule built from the rooms they
actually stood in. Progress earns XP and currency; currency buys outfits for Vasily, a
pompous Hermitage cat who believes he owns the Winter Palace and narrates the whole thing.

The tone is Vasily's, not a museum label's. Prompts speak to a child, rewards are frequent,
and nothing scolds. Remembering dates is not what makes a child enjoy a museum — ADR 0006
settled this after the first demo, and it is the single most important thing to keep in
mind when judging a proposed feature.

The first and only module at launch is the **State Hermitage Museum**. The architecture
treats the Hermitage as one `place` among many, but we ship one.

### The core loop

This is the product. Everything else is support.

```
choose course → visit halls → quests + activities in the room → story reward
      ↑                                                              │
      │                                                              ↓
      └──── XP, currency, Vasily's wardrobe ←── compete ←── spaced review afterwards
```

**The quest is what gets a child to look.** It is a multiple-choice task answerable only
from inside the room, and its picture is deliberately withheld until the child has solved
it, so the app cannot give the answer away. Solving it unlocks a short true story. This is
the moment the product either works or doesn't. See ADR 0006.

**The spaced-repetition deck is what makes the visit stick.** It is the only mechanism that
converts a visit into retained knowledge, and retention is the product's claim to being
educational rather than a pedometer with paintings. For school-age children it is the
difference between a fun afternoon and something they can tell a teacher about; for
pre-schoolers its value is unproven and probably low — see §3.

A feature that does not feed the quest loop, feed the deck, or make either more appealing
to a child is a candidate for cutting.

### Visiting is two modes, both legitimate

A hall is checked in by answering a **knowledge-proof question** — something countable and
stable that is only visible from inside the room ("how many windows are on the far wall").
No GPS, no beacons, no Wi-Fi fingerprinting, no anti-cheat. See ADR 0004.

Because the museum publishes panoramas for nearly every hall, those questions are
answerable from home. Rather than police this, we make **virtual visiting a first-class
mode** that awards reduced XP and no "was there" badge. This converts an unwinnable
anti-cheat problem into a feature, and it means the entire product can be demonstrated
without anyone travelling to Palace Square.

## 3. Who it is for

**Children.** This was settled by demo feedback and recorded in ADR 0006: the audience is
kids and teenagers, and an academic tone is a failure. Pre-schoolers were added to the
target later and are a materially different design problem from school-age children — the
two are separated below because conflating them is the easiest way to build something that
serves neither.

We have **not** done user research beyond the first demo's feedback. Everything below is a
design assumption, and should be presented to a supervisor as one.

### School students, roughly 7–14 (primary)

Reads fluently in Russian, is comfortable with a phone, plays games, is competitive with
friends. Is at the museum because a parent or a teacher brought them. Will engage
seriously with a looking-task and will absolutely try to beat a friend's score.

This is the persona the product is actually built for today, and nearly every shipped
feature fits them: quests, battles, the review deck, the detective missions, Capture the
Hermitage. **Design for this persona by default.**

### Teenagers, roughly 15–17 (secondary)

Reads English as well as Russian, finds anything childish embarrassing, and is the hardest
group to hold. Vasily's tone has to stay dry enough not to insult them. Competition and
the 360° exploration modes are what work here. We are not building a separate experience
for them; we are avoiding patronising them.

### Pre-schoolers, roughly 4–6 (tertiary, and currently unserved)

**Cannot read.** This is not a minor adjustment — it invalidates most of the current build.
Every quest, story, hint and menu label in the app is text, every string is a bilingual ARB
entry, and a non-reader gets nothing from any of it. Also has no phone of their own, a
usable attention span of 10–15 minutes, and no interest in a 30-day review schedule.

What *already* works for them, essentially by accident: the night gallery memory game
(matching picture fragments, no reading), the artist's studio (drawing, no reading), and
the counting form of the knowledge-proof check-in ("how many windows are on the far wall")
— which is close to an ideal pre-school museum task.

What would be needed to serve them properly: spoken prompts in Vasily's voice, picture-only
answer options, no timers, sessions bounded to ~15 minutes, and a parent-held device model.
**None of this is built, and none of it is scheduled.** Until it is, the honest statement
is that we support pre-schoolers through a handful of wordless games and nothing else.

### The accompanying adult (not a user, but decides everything)

A parent or a teacher. They install the app, hold the phone for the youngest children, pay
attention to whether the child is safe and whether the visit got easier, and are the reason
§7's children's-data requirements exist. A teacher with a school group of 25 is a distinct
and much larger opportunity that we have not designed for at all — see §10.

**Not for:** adults visiting alone, art-history students needing a reference work, tourists
wanting a general city guide, or anyone expecting an audio-guide replacement.

## 4. Goals and non-goals

### Goals

| # | Goal | How we know |
|---|---|---|
| G1 | A child looks closely at a room instead of walking through it | Quests solved per hall visited |
| G2 | A child completes a themed route instead of being dragged | Course completion rate |
| G3 | A child still knows something a week later | Review sessions per completed course; day-7 recall accuracy |
| G4 | The app works with the phone in airplane mode, inside the building | Rehearsed in every demo; see §7 |
| G5 | Every surface works in Russian and English | CI fails on a missing key |
| G6 | Children's data is handled lawfully | §7; reviewed before any public release |
| G7 | Six people can each own and defend a vertical slice | Slice table; commit balance |

G7 is an academic goal rather than a product goal, and it is real: this is a graded team
project and an unbalanced contribution record is a failure mode regardless of product
quality.

### Non-goals

Stated so that we can decline them quickly and without re-litigating:

- **Indoor positioning, beacons, anti-cheat.** Settled in ADR 0004.
- **A museum partnership.** We assume no cooperation from the Hermitage and no access to
  anything they have not already published.
- **Ticketing, payments, real money.** Currency is cosmetic and internal.
- **User-generated content as a public feature.** Studio drawings stay on the device.
- **Social graph, chat, follows, free-text anything.** Competition is code-based and
  ephemeral. With an audience of children this is a safety requirement, not a scope cut:
  there is no surface on which one child can send another child arbitrary text.
- **Advertising, and any monetisation aimed at a child.**
- **A separate pre-school app.** If we serve pre-schoolers, it is through modes inside this
  app, not a second product.
- **Multi-city or multi-museum at launch.** The data model allows it; we ship one place.
- **iOS before Sprint 4.** Android and web only.
- **Microservices, GraphQL, event buses.** Six people, one semester. See AGENTS.md §5.

## 5. Requirements

Priorities: **P0** — the product is not the product without it. **P1** — needed for a
credible demo. **P2** — wanted, cuttable.

### 5.1 Age-appropriateness (P0, cross-cutting)

Applies to every feature in this section. A violation here is a bug, not a preference.

- **Nothing punishes.** No lives, no streak loss, no failure state. A wrong answer invites
  another try, in Vasily's voice.
- **No timer on anything a child must do to progress.** Timers are permitted only in
  opt-in competitive modes, and never on the museum route.
- **Sessions are bounded.** A course is sized to be finished by a tired child: 5–10 halls,
  and a stated duration the accompanying adult can plan around.
- **Reading level is primary-school Russian.** Short sentences, concrete nouns. If a
  10-year-old needs an adult to parse a prompt, the prompt is wrong.
- **Nothing a child sees is user-generated.** All text is authored content we control.

### 5.2 Visiting (P0)

- A place lists **courses**: themed routes of 5–10 halls with a stated duration and a short
  priming lesson shown before the route begins.
- Each hall can be checked into **physically** (knowledge-proof question, full XP, "was
  there" badge) or **virtually** (reduced XP, no badge).
- Each hall carries **3–5 alternative** knowledge-proof questions, so a repeat visitor
  gets a different one and a single stale question cannot block progression.
- A wrong answer is rejected with a friendly message and may be retried. It is not a
  punishment mechanic.
- **All of the above works offline.** Check-ins queue locally and sync on reconnect.
  No network call may exist on a code path that runs inside a museum.

### 5.3 Quests and stories (P0)

The feature that makes a child look at the room, and the reason ADR 0006 exists. A quest is
a short multiple-choice task in one of two modes:

- **`hall`** — answerable only by looking around the room. Its picture is shown *only after
  solving*, so the app never gives the answer away. This is the mode that does the work.
- **`anywhere`** — picture shown with the question, so it can be played at home and used as
  battle material.

Solving a quest unlocks a one- or two-sentence **true story** about the work. The story is
the reward; children remember stories and do not remember dates.

Quest completions ride the same offline outbox as check-ins, so they work with no signal
and cannot double-award. The server decides the reward.

### 5.4 Activities (P0)

Short exercises attached to halls: guess the year, find the detail, attribution, timeline
sort. These are now primarily **raw material for the review deck and for battles** rather
than a thing a child does for its own sake — ADR 0006 moved the in-room burden onto quests
precisely because date-recall is not what makes a child enjoy a museum.

### 5.5 Review (P0)

- A spaced-repetition deck built **only from halls the user has actually visited**. A card
  for a room you have not entered must never appear.
- Successful recalls expand intervals: 1 → 3 → 7 → 14 → 30 days. A missed card returns
  within the session and is rescheduled after 10 minutes.
- The deck must be fully usable offline, and must survive an app restart.
- Review awards **no XP or currency**. It is its own reward; paying for it would invite
  grinding and corrupt the schedule. See ADR 0007.

### 5.6 Progression and economy (P0)

- XP and currency are **server-authoritative and append-only**. The client sends events —
  never amounts, never balances. See ADR 0003.
- Physical visits out-earn virtual visits. Currency buys outfits for Vasily only.
- Practice modes (battles against the cat, missions, studio, panorama exploration, photo
  hunts) award **local** progress and **never** XP or currency. This boundary is what
  stops the side content from becoming an XP farm that bypasses the museum.

### 5.7 Competition (P1)

Battles between two children over five rounds, drawn from the course's guess-the-year
exercises and `anywhere` quests. **Async**: one player starts and gets a short code, a
friend joins and plays the same rounds whenever they can. **Live**: both play at once over
a WebSocket, with a round timer and a speed bonus — the one use of WebSockets AGENTS.md
allows. Plus a weekly leaderboard.

The server holds the answers and scores; the client never sends points.

Safety constraints, which are requirements and not polish: pairing is by **ephemeral
six-letter code only** — no search, no friend list, no way to reach a stranger. There is no
chat and no free-text field anywhere in a battle. Display names are the only user-chosen
string in the product and must be moderated or constrained; this is unresolved (§10).

Battles need the server. They are the one part of the product that is honestly online, and
the UI must say so plainly rather than failing silently.

### 5.8 Play-at-home content (P2)

Challenge Vasily, detective missions, night gallery, artist's studio, Capture the
Hermitage, Hermitage 360°, photo hunts. All offline, all local-only progress.

For a child audience these are **not** filler: a museum visit happens once, and the weeks
between visits are when a child either keeps the app or deletes it. The night gallery and
the studio are also the only things in the product a pre-schooler can currently use at all.
They remain P2 against the museum loop, but the earlier framing of them as a distraction
was wrong — see the revised risk in §9.

### 5.9 Accounts (P1)

A child must be able to complete an entire museum visit **before ever creating an
account**. Sign-in exists for sync and competition, not for entry. This is now a
children's-data requirement as much as a UX one: the less we collect, the less we must
protect.

Email/password today; Yandex ID OAuth from Sprint 3. JWT access + refresh, session kept on
the device so a child signs in once. ADR 0006 flags the obvious problem — **collecting
email addresses from minors raises consent questions we have not answered.** Guest accounts
or parental consent, decided before any public release. See §7 and §10.

## 6. Content requirements

Content is the part most likely to embarrass us in front of a supervisor, so the rules are
strict.

- **Never invent a fact about the Hermitage.** Every hall, exhibit, date and attribution
  carries a cited `source_url`; a quest's answer must be checkable from it and its story
  from `story_source_url`. No source means the field stays empty and gets flagged. A wrong
  date in a quiz is worse than a missing one — and a wrong fact told to a child who repeats
  it to a teacher is worse still.
- **Written for a child, in Vasily's voice.** Short sentences, concrete nouns, no museum
  register. Translated content must be rewritten for a child in the target language, not
  transliterated from the other one.
- **Age-screened.** The Hermitage collection contains nudity, violence and death. Course
  and quest selection must consider the audience; this needs an explicit editorial rule
  that does not yet exist (§10).
- Every user-facing string exists in **ru and en**. A missing translation is a build
  failure, not a TODO.
- Content lives as YAML in `content/`, validated against JSON Schema in CI, seeded to the
  database. Never hardcoded in Dart or Python.
- Unverified content carries `verified: false`, renders behind a banner, and **must not be
  presented in a demo as real material**.
- Museum imagery and panoramas are used under the Hermitage's published image usage policy
  for a **private educational project**. Public redistribution requires a separate rights
  review that has not happened. See §9.

**Current state: all shipped course content is placeholder and marked unverified.**
Replacing it with sourced material is the single largest piece of outstanding product
work, and it is not technically hard — it is just unglamorous and nobody has volunteered.

## 7. Non-functional requirements

**Offline (P0).** The in-museum experience works in airplane mode. This is a hard
requirement, not a polish item. The demo rehearsal is: switch the network off mid-session,
check into a hall, show it works, reconnect, show it syncs. That thirty seconds is the most
convincing part of the demo.

**Bilingual (P0).** RU and EN, switchable live.

**Durability.** Local data survives app restart. Sync is idempotent: every event carries a
UUID key, the server stores append-only per user and returns maxima, so a replayed queue
cannot double-award.

**Children's data (P0, unresolved).** Our users are minors, which raises this from hygiene
to a legal requirement, and it is the single least-developed area of the product.

- **Collect as little as possible.** Today that means: an email, a password hash, a display
  name, and gameplay events. No location — we have no positioning, which makes this easy to
  honour. Photos for photo hunts are compared on-device and never uploaded; Android camera
  output goes to a temp file deleted after reading. Drawings never leave the device.
- **A full visit must be possible with no account at all** (§5.9).
- **Consent for a minor's email is an open legal question** flagged in ADR 0006 and still
  unanswered. Russian personal-data law governs; nobody on the team has checked what it
  requires. This must be resolved before the app is public, and it may force guest accounts.
- **Deletion.** A parent must be able to erase a child's account and data. Not built.

**Accessibility for small hands and young eyes.** Large tap targets, high contrast, no
dependence on fine motor precision or fast reaction. Not audited.

**Performance.** Targets are not yet measured. Cold start and panorama memory on a mid-range
Android device are the two places I expect trouble, and neither has been profiled. The
device a child is handed is usually an old one, which makes this worse than it sounds.
Stated as an open question in §10 rather than invented as a number here.

## 8. Success metrics

**None of these are instrumented.** We have no analytics, no users, and no baseline. They
are stated so that we build toward something measurable, and so that nobody presents a
vanity number to a supervisor.

| Metric | Why it matters | Target |
|---|---|---|
| Quests solved per hall visited | G1 — did the child actually look | ≥ 1 |
| Course completion rate | G2 — did the child finish or get dragged out | TBD after first real use |
| Review sessions per completed course | G3 — the retention loop | ≥ 2 |
| Day-7 recall accuracy | G3, the honest version | TBD |
| Share of check-ins that are physical | Are we getting children into the building | TBD |
| Offline check-ins that sync cleanly | G4 — correctness, not engagement | 100% |
| Commit balance across six members | G7 | No member below half the median |

The last one is the only metric we can currently measure, and `tools/commit_balance.py`
measures it.

Note the tension: instrumenting these means collecting behavioural data about children,
which §7 says to minimise. Server-side gameplay events we already store are fine; a
third-party analytics SDK in an app for minors is not, and should not be added without the
consent question in §10 being answered first.

## 9. Risks

**Children's data is unresolved and it is now the top risk.** We are building for minors
and collecting their email addresses, with no answer on consent, no deletion path, and
nobody on the team having read what Russian personal-data law requires. ADR 0006 raised
this on 2026-10-03 and it has not moved since. Unlike every other risk here, this one has a
failure mode that is not "bad grade." *Mitigation:* someone owns the consent question this
sprint; default to guest accounts if the answer is unclear.

**Pre-schoolers are a stated target the product cannot serve.** Everything is text, and
they cannot read. We either build spoken prompts and picture-only answers, or we say
plainly that the supported range starts at 7 and pre-schoolers get the wordless games. The
current position — claiming them as a target while shipping nothing for them — is the
worst of the three. *Mitigation:* pick one, this sprint, and write it down here.

**No verified content, for an audience that repeats what it is told.** All shipped course
content is placeholder. For adults this was embarrassing; for children who will tell a
teacher what they learned, shipping an unverified fact is a genuine harm. The `verified:
false` banner protects us in a demo but not in use. *Mitigation:* verified content is the
gating item for every remaining sprint.

**The balance between museum content and play-at-home content.** I previously called this
the top risk, on the reasoning that battles, missions, the studio and panoramas do not feed
the core loop while course content sits unverified. With a child audience that judgement
was too harsh and I am revising it: a child's museum visit happens once, and retention
depends on something existing in the weeks between visits. The night gallery and studio are
also the only parts a pre-schooler can use. The real risk is narrower — it is that the
*ratio* keeps drifting, and that there is still no verified Hermitage fact behind any of
it. *Mitigation:* no new play-at-home mode until a verified course ships.

**Content provenance is a live liability.** Panorama assets are Hermitage copyright, marked
"private educational project, public redistribution requires a separate rights review."
This is fine while the repository is private. It is not fine if the graded repository is
made public, and nobody has done the rights review. *Mitigation:* decide before the clean
repo goes anywhere near public.

**Knowledge-proof questions rot.** Rooms get rehung, objects move, a countable thing stops
being countable. 3–5 alternatives per hall mitigates but does not solve it. *Mitigation:*
accept; add a "this question is wrong" report path if it bites.

**Photo-hunt matching is unvalidated.** Scoring uses local luminance contrast; ADR 0012 is
candid that lighting, perspective and framing produce false positives and negatives, and
that thresholds need real museum photographs to tune. One CC-licensed regression fixture is
not a benchmark. *Mitigation:* keep it P2 and keep it away from XP, which it already is.

**Six people, one semester, uneven contribution.** The slice structure exists for this.
Commits authored under unattributable names actively undermine it.

**No migration infrastructure.** Local development uses `create_all`; schema changes mean
deleting `local.db`. Production needs reviewed Alembic migrations before any real data
exists.

## 10. Open questions

1. **What does Russian law require before we hold a child's email?** Blocking for public
   release. Nobody owns this.
2. **Do we commit to pre-schoolers or scope to 7+?** Audio prompts and picture-only answers
   are weeks of work in a slice nobody owns.
3. **What is the editorial rule for mature subject matter** in a collection full of nudity
   and violence? Needed before content authoring starts in earnest.
4. **Display names** are the only child-authored string in the product. Constrain to a
   picked list, or moderate?
5. Which course ships as the first **verified** content, and who writes it?
6. **School groups.** A teacher with 25 children is a much larger opportunity than a parent
   with one, and the Hermitage already runs school excursions. We have designed nothing for
   it. Worth a sprint, or out of scope for the semester?
7. Does the clean repository go public? If yes, the panorama assets must come out.
8. Cold-start and memory budget on an old mid-range Android device — unprofiled.
9. Is Yandex ID still the right login for Sprint 3, given email/password already works —
   and does it even permit accounts for minors?
10. Do we ship a territory duel or a co-op paired visit in Sprint 4? The demo script says
    pick one; nobody has picked.
11. What happens to a child's review deck if a hall's content is corrected underneath them?

## 11. Release plan

Sprint demos every 2–3 weeks are the deliverable. `docs/demo-script.md` is the operational
version of this section and defines what must be clickable; it wins on detail.

| Sprint | Target |
|---|---|
| 1 | Place → course → hall list; physical and virtual check-in; offline sync; profile |
| 2 | Activity engine, review deck from visited halls, currency and shop |
| 3 | Yandex ID, live RU/EN switch, async duel, weekly leaderboard |
| 4 | Territory duel **or** co-op paired visit; polish; iOS |

Sprints 1 and 2 are substantially built. Sprint 3 is partially built. The gating items are
not code: **verified content**, the **consent question** (§10.1), and the **pre-school
decision** (§10.2). All three are decisions somebody has to own, and none is owned.

---

## Appendix — where the decisions live

| ADR | Decision |
|---|---|
| 0001 | Monorepo and stack |
| 0002 | Offline-first |
| 0003 | Append-only ledger |
| 0004 | Knowledge-proof check-in; virtual visiting |
| 0005 | Two-repo workflow |
| 0006 | Kids' quests and battles |
| 0007 | Local spaced review |
| 0008–0012 | Missions, studio, territory battles, panoramas, art recall and photo hunts |
