# ADR 0016: Connected cases, discoveries and visit souvenirs

Status: accepted, 2026-11-09.

## Purpose

Give short adventures a conclusion and a lasting discovery, without adding a menu of
unrelated mechanics. All additions work offline and in Russian and English.

## Decisions

1. **The postcard with no caption** is a five-task case with distinct home and museum
   versions. Four collected clues lead to a final deduction. Museum players observe
   Hals and Heda in room 249 and Rembrandt in room 254; no paintings are shown on
   museum question screens. Home players inspect bundled originals independently.
   The mixed-up postcard is explicitly Vasily's fictional game, not museum history.
   The case has a stable story ID at home and a run-scoped ID in the museum. Its
   clue board follows this run's checkpoint. Case tasks are excluded from ordinary
   route and daily generation. App, stub and server enforce prerequisites.
2. The **discovery notebook** derives entries from the accepted/pending task journal,
   with aliases allowing home and museum observations to discover the same detail.
   Eleven entries form four collections. Locked entries contain no answer images
   or titles. Illustrations crop the existing attributed photographs in the UI;
   architecture entries use symbols. Collection completion adds feedback, not new
   currency. Entries remain device-local until their task events sync normally.
3. **What changed?** is a separate three-level solo home chapter. Players study the
   original, then identify a covered detail or a mirrored placement. Each altered
   version is prominently labelled as Vasily's playful copy. The bundled originals
   are unchanged. Revisiting the original is free and untimed. The server checks
   the exact submitted answer. Its separate checkpoint preserves the main, daily
   and detective-case progress.
4. A completed museum run offers a **visit finale** with rooms, solved task count
   and a favourite discovered detail. Saving creates one postcard per story run,
   stored per account on this device. Saving or reopening awards no XP or coins.
   Profile opens the notebook; its second tab contains postcards. There is no
   sharing/upload dependency and no server postcard persistence in this version.
5. **Contextual Vasily** inspects clues with a magnifying glass, shrugs when admitting
   his own mistaken claim, and presents cards or collections. Equipped outfits are
   preserved in feedback. Outfit changes restart the profile animation. Foreground
   dialogue accepts a motion, while reactions beside tasks stay inline and never
   block Next task. Reduced-motion and disabled tickers stop animation.

## Content and continuity

Facts and crops reuse the sourced expedition photographs. They retain the existing
human-verification warning. No new museum attribution or historical claim is invented.
Existing main and daily task identities remain pinned. The new complete case does
not reuse the earlier three-puzzle shortcut's checkpoint ID.

## Validation

Tests cover both complete case flows, early deduction rejection, changed-copy wrong
answers and free reinspection, notebook unlock/persistence, collection completion,
postcard completion/ownership/idempotency, and mascot poses with every outfit.
Responsive tests exercise 320/390/1366 widths with 1.5x text in both languages.
