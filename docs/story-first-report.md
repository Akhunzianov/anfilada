# Story-first redesign — implementation report

Date: 2026-11-04. Branch: `slice/1-story-first`. Changes are local and uncommitted.

## Implemented

- Fresh launch asks At the museum / At home, including after a browser reload.
  Choosing a location enters its saved story immediately. Name and sign-in are optional.
- Removed the old 13-step feature tour and four-tab shell. Active stories contain
  the current task, progress, contextual help, feedback, Continue and exit.
- Museum chapter: three existing observation quests in room 249, then a painting-order
  recall task and an ending. It does not fabricate a physical check-in.
- Home chapter: an actual embedded panorama, a painting hotspot, matching fragments,
  strip restoration, a picture question and a small drawing, followed by an ending.
- Checkpoints, wrong attempts, matching/ordering state and drawings persist per owner
  and location. Drawing survives advancement to the ending. Failed saves do not advance
  progress; leaving after a failed save asks before discarding unsaved work.
- Normal quiz answers queue existing quest events locally. Rewards sync outside the
  story; all other practice steps retain the existing no-XP boundary. A replay cannot
  earn the same quest reward again.
- Resting screen prioritises Continue, then profile, location change and collapsed
  optional activities. Every optional entry has an explanation sheet. Profile,
  wardrobe and optional activity routes retain a clear story return.
- Bounded notebook compositions, stacked phone layouts, warm neutral surfaces and
  new original ginger Vasily illustrations. Bow, top-hat and crown variants are
  consistent with the new character; default Vasily has a celebrating reaction.
- Stories live in `content/stories/adventures.json`, exported by the existing bundle
  tool. Bilingual text and task references are validated in the content pipeline.
- Updated AGENTS.md, the current demo script, README and ADR 0013. Earlier PRD notes
  are preserved with a pointer to the superseding navigation decision.

## Verification actually run

- Flutter analysis: no issues.
- App tests: 167 passed, including complete stories on phone/notebook, optional info
  and return navigation, reward delivery, save failure and an in-flight owner change.
- Backend tests: 82 passed.
- Content tests: 16 passed across stories, missions, studio, territory and panoramas.
- Content validator: 0 errors, 47 existing verification warnings.
- Exported app bundle freshness check: passed.
- Dart formatting check: 144 files, 0 changes after formatting.
- Ruff check for changed Python tools: passed. Whitespace check: passed.
- Release web build with locally bundled renderer resources: succeeded.
- Browser: inspected the opening at notebook and phone sizes, played a museum task,
  observed progress update, exited to rest, and confirmed 25 XP / 5 coins in profile
  with 0 physical hall visits. Embedded home panorama was inspected in-browser too.

## Review boundaries

The requested redesign spans the old slices. Changes explicitly include shared
router/providers/bundled-content files, profile/auth, design widgets, new story code,
translations, content/export/validation and content CI. Seven pre-existing Dart files
received formatter-only changes so the full formatting check passes.

No backend model, migration, dependency or reward value changed. Guest API storage is
separate from demo/account storage. Existing local PRD/README work was retained.

## Remaining limitations

- These are the first complete chapters, not an extensive multi-chapter campaign.
- Story checkpoints/drawings stay on this device and do not migrate when a guest
  signs into an account; each owner retains separate progress.
- Existing museum facts are sourced but still marked unverified. Human source and
  in-room checks are required before presenting that material as verified.
- Camera/photo matching and multiplayer remain optional standalone activities.
  They are not prerequisites for either story.
- Browser verification and automated widget tests were run; a physical Android
  device and an actual family visit were not tested.
- Vasily's illustrations have provenance but no editable vector master for the new
  rendered identity. The older SVG remains a legacy asset, not its source.
