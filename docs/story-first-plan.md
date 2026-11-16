# Anfilada: story-first redesign

Status: implementation brief, 2026-11-04. Implementation is on `slice/1-story-first`; see ADR 0013 for current behaviour. This records the user's revised direction;
it describes intended behaviour, not functionality already implemented.

## Product rule

Opening Anfilada should feel like starting an adventure with Vasily. A child should
not have to understand the application's feature catalogue to play.

The ordinary flow is: choose where you are, enter the story, complete the task in
front of you, discover what happens next. There is one prominent action at a time.
Leaving is always possible and never loses progress.

## 1. Opening and navigation

Every fresh launch asks "Where are you playing?" with two large, labelled choices:
"At the museum" and "At home". No permission prompts, name form, feature catalogue,
or account wall should interrupt this first decision. Language can follow the device
with a small, labelled language control available on this screen.

Selecting a location immediately enters that story at its saved position. The first
story beat contains the invitation to play; there is no intervening course or chapter
selection screen. Changing location later resumes the other story independently.

Active story:

- A compact chapter/progress indicator, the current story beat, and its task.
- One prominent contextual action, such as "Find the first clue", "Let's look closer",
  or "Follow Vasily". Labels describe what happens; avoid the generic "Open mode".
- A clearly labelled exit. No tabs, shop, profile icon, feature shortcuts, chapter
  selector, difficulty selector, leaderboard, or unrelated calls to action.
- Task-essential controls remain: answers, drawing tools, panorama movement, hints,
  and accessible alternatives. The two-action rule concerns navigation, not the
  controls needed to do the task.
- Wrong answers keep the user in the task, with helpful feedback. No lost lives,
  compulsory timers, or currency required to continue.
- Completed tasks show a discovery and a single Continue action. A brief celebration
  must not interrupt the story with a modal or require an extra reward-claim screen.

Exit opens a small resting screen:

1. A dominant "Continue the adventure" card with the saved chapter.
2. Profile: name, language, existing personal information, discoveries and Vasily's
   wardrobe. The existing shop belongs here; no new personal-data fields are needed.
3. A secondary "Change where I'm playing" action.
4. A quiet "More activities" disclosure for intentional exploration.

The profile and wardrobe retain a clearly labelled return to the adventure. Optional
activities use the same resting screen as their return destination. Browser/device
Back follows the same leave/resume model; it must not uncover an obsolete tab hub.
An unfinished stroke or answer must be saved before leaving; warn only if saving
fails or genuinely unsaved work would be discarded.

## 2. Optional activities

Existing standalone activities remain reachable outside the story, behind "More
activities". They are visually attractive and readable but receive less emphasis
than Continue. Do not make them cryptic or deliberately difficult to use.

Each entry includes a plain-language name, a short explanation, and an accessible
information button. Its sheet explains what to do, whether it needs another player
or a server, whether progress is saved, and which rewards apply. Do not require an
information sheet before every play. No explanation should expose implementation
details such as database tables or event queues.

## 3. Two actual stories

Use a common fictional premise: Vasily is assembling a little cabinet of discoveries.
Each task adds a meaningful piece to it. The cabinet is a visual record of things
noticed, not another currency or an excuse to make every old feature mandatory.
Clearly distinguish fictional narration from sourced facts about the collection.

The two lines have independent checkpoints and narratives. They may share artwork,
but completing one must not automatically complete the other. Location never
automatically proves physical presence or grants physical check-in rewards.

### In the museum: "Vasily's missing notes" (working title)

Premise: help Vasily reconstruct notes about a small section of the collection by
looking closely at the real works. Keep the first demo in a small, supported area.
Do not invent room connections or imply that the user's location is detected.

First playable chapter:

1. Vasily explains the case and gives an explicit starting hall number and artwork
   clue. One action begins the search.
2. Find an artwork from an existing hall quest; do not reveal its answer image early.
3. Answer a detail question by looking at it. Reveal the existing sourced story.
4. Complete one more observation task and add its discovery to the cabinet.
5. A short ending shows the completed page and saves the chapter.

The starting-location instruction needs "I'm not in this hall" help, leading to an
honest supported starting point or an exit/change-location choice. It must not leave
someone wandering through the museum to satisfy an unexplained locked step.

Next interactive additions, after this chapter works:

- Tap the detail on a reference image after finding the physical work. Supply large
  target regions and a labelled alternative for users who cannot tap precisely.
- Assemble a few image fragments to reveal the next clue.
- An optional photo task when permitted and when image input works; refusal or poor
  matching must have an observation-based alternative and must not block the story.

Keep the phone interactions short. No obligatory drawing session or speed battle
while the family is standing in front of a painting.

### At home: "Vasily's cabinet of discoveries" (working title)

Premise: explore the museum with Vasily and rebuild a cabinet page from images,
memories and clues. All materials are available locally before play.

First playable chapter:

1. Vasily opens the case and introduces a single work from the bundled collection.
2. Solve an existing anywhere/picture quest, then discover its sourced story.
3. Complete a short memory interaction using the existing memory mechanic.
4. Reveal the finished cabinet page and the chapter ending.

Next integrated tasks:

- Enter a specific supported panorama with a specific target; success must be
  defined by an action, not merely opening the panorama explorer.
- A short drawing task with a reference supplied by this story. The current copy
  mode requires visited halls, so it cannot be inserted unchanged into a fresh
  at-home story. Do not fabricate visits to unlock it.
- Order image fragments, match a detail to a painting, or compare two images to
  find a difference. These require reviewed assets and authored targets, not just
  a new button on a menu.

No museum visit, camera, multiplayer partner, or timed duel is required for the
at-home chapter. Existing missions, panoramas, studio and practice battles can
appear in later chapters only when their interaction serves a story beat.

## 4. Integrating tasks rather than linking menus

The current journey routes into feature hubs such as /missions and /review. The
replacement needs a story player that selects a concrete task and owns the framing,
progress and transition to the next beat.

Implement a small task contract:

- Input: story ID, stable step ID, concrete content/task ID, location and saved state.
- Output: in progress, completed, or exited, with the task's existing result.
- Completion is emitted after the required interaction is successfully saved.
- Story completion never grants XP directly. Existing quest/visit events keep their
  existing reward rules and idempotency protections.
- Replay may show completed content without issuing duplicate rewards.

Refactor reusable task bodies out of their standalone navigation where necessary.
The story presents them directly without a second hub, start screen, free-play
menu, next-random-quest button, or a back stack that leaks into another mode.

Save story and task progress per account/device owner, story ID and content version.
Persist before advancing. Keep location progress separate from shared achievements.
Handle pending writes, reload, account changes and missing content explicitly.
Do not count opening an activity as completing it. Reading a short introduction
may finish on Continue; a game must finish through its actual interaction.

Preserve standalone activity access through their existing routes where possible.
No backend/schema expansion is needed for the first story checkpoints if they
remain device-local; label that storage boundary honestly.

## 5. Design and Vasily

Visual direction: a warm illustrated adventure journal, with a confident, expressive
cat host. Use a quiet paper-like background, deep green, warm ink and a small set of
bright accent colours. Real artwork and the mascot supply the visual interest.
Reduce gradients, floating containers, repeated circles and heavy shadows.

Vasily must be a designed character, not an emoji replacement dropped in a badge:

- Distinctive silhouette: a round, substantial palace cat, oversized paws, expressive
  eyebrows and a curled tail. An emerald neckerchief is the consistent signature.
- Personality: theatrically confident, curious, occasionally caught making a small
  mistake. He celebrates with the player and never belittles a wrong answer.
- First asset set: welcoming/pointing, curious/thinking, celebrating, and a small
  resting/profile pose. Keep proportions, markings and costume anchors consistent.
- Outfits remain recognisable additions to the same character, including the
  existing crown, bow and top hat; no unrelated cat per skin.
- Commission/create and inspect one hero illustration first in the actual opening
  screen layout, then derive the other expressions. Preserve an editable source and
  record provenance. Do not use a random image from search or recolour a stock emoji.
- Begin with subtle entrance/feedback motion; respect reduced-motion preferences.
  A full animation system is a later enhancement, not a prerequisite for clear play.

Screen compositions:

| Screen | Phone | Notebook |
|---|---|---|
| Location choice | Vasily greeting and two large illustrated choices | Balanced hero illustration and two choices in a centred composition |
| Story beat | Short narration, generous task area, reachable primary action | Bounded two-column stage: narration/character and task, no full-width mobile cards |
| Task feedback | Inline discovery and Continue | Same task remains anchored; discovery replaces its prompt area |
| Rest/profile | Continue first, then profile and optional disclosure | Calm bounded layout with Continue dominant and profile/wardrobe grouped |

Use layout-driven breakpoints, readable line lengths and task-specific image sizing.
Check at 360x800, 390x844, 768x1024, 1366x768 and 1440x900, including browser zoom,
keyboard navigation and long RU/EN copy. Essential controls must remain reachable
without horizontal scrolling. The notebook layout should use space intentionally,
not merely add empty margins around a tiny phone screen.

## 6. Build order and handoffs

### A. Lock the first chapters and visual composition

Write both chapters beat by beat, choosing concrete existing content IDs. Review
their sources. Sketch location choice, story/task, feedback and rest/profile.
Place Vasily's hero concept in the opening composition. Agree on this before
building extra activity types.

Deliverable: two complete short scripts and reviewable screen/character compositions.

### B. Prove the story player with one task

Add location selection, a story-specific task player, local checkpoints and exit/
resume. Integrate one real quest directly. Remove tab navigation from this flow.
Make the entry choice appear on a fresh launch even when progress already exists.

Deliverable: choose either location, answer a task, exit, resume, and reload without
losing or mixing progress. Guest play must work; the current server-build router
redirects signed-out users to login, which must change deliberately rather than be
ignored during implementation. Existing sync/account partitioning must survive.

### C. Finish the two small chapters

Add their remaining tasks, sourced discoveries, visual progress and endings. Ensure
the story provides required context/assets instead of depending on achievements
from another feature. Keep both lines completable by a fresh guest profile.

Deliverable: two complete adventures without visiting an activity catalogue.

### D. Rest/profile and intentional extra activities

Make Continue unmistakable. Retain name, language and wardrobe. Move optional
activities behind the secondary disclosure, with useful information sheets.
Keep return-to-story visible throughout this area.

### E. Apply visual design, verify and rehearse

Design work starts in A alongside engineering; final integration and responsive QA
happen here. Integrate the approved mascot and expressions, adjust task layouts,
and rehearse both fresh and resumed stories on phone and notebook sizes.

For tomorrow, protect A-E with short chapters using existing mechanics. Add new
interaction types only after both flows work. First expansion: detail tapping and
image fragments, then targeted panorama and drawing integration. Their production
and testing are separate tasks, not claims about tomorrow's build.

Suggested six-person split:

| Owner | Responsibility | Integration boundary |
|---|---|---|
| 1 | Design system, responsive frame, entry/rest navigation | Owns router and shell integration |
| 2 | Story state, checkpoints, exit/resume and account isolation | Agrees task completion contract with 3/4 |
| 3 | Museum script and concrete task integration | No feature menus inside the story |
| 4 | Home script and concrete task integration | Fresh users need no visit prerequisites |
| 5 | Vasily artwork, expressions and wardrobe integration | Agrees asset sizes/poses with 1 |
| 6 | Content/RU/EN review, flow tests, build and rehearsal | Shared translations coordinated through this owner |

These packages cross the old slice boundaries. Record affected shared files in the
implementation report; the user's redesign explicitly includes those areas.

## 7. Acceptance checks

- Fresh launch offers only the two clearly explained location choices as primary
  destinations; neither requires a name or account to begin.
- Choosing a location enters its story directly. Existing progress resumes there.
- Every story beat has one obvious next action and a clear exit; task controls and
  contextual help are understandable, labelled and keyboard accessible.
- No step routes into a feature-selection hub or leaves the user to choose the next
  task. A correct answer advances through feedback to the next authored beat.
- Wrong answers, replay and double taps do not duplicate completion or rewards.
- Progress survives reload and exit, stays separate between locations and accounts,
  and is not advanced when persistence fails.
- Profile, wardrobe and optional activities always have an obvious story return.
- Information sheets explain every optional activity before someone commits to it.
- Both chapters finish offline from a fresh guest state with bundled content.
- Museum tasks never falsely report a physical visit from choosing the museum mode.
- Phone and notebook screenshots are reviewed; no stretched cards, hidden primary
  actions, overflow, unreadably long lines, or tiny mascot on the opening screen.
- Vasily uses consistent original illustrations and recognisable outfit variants.
- Run meaningful story/state/widget tests, existing app tests, flutter analyze,
  content validation and a release web build. Rehearse the exact demo sequence.

## 8. Baseline before implementation

This plan does not implement any of the above. At the time of writing, the existing
build opens the 13-step journey, displays four tabs, shares one journey across
locations and links out to feature hubs. The local PRD and README edits are preserved.
Existing museum content is sourced but remains unverified until human review.
No code, asset, dependency, server or reward change is included in this document.
