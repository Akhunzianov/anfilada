# Connected-case developer review — 9 November 2026

Scope: the postcard case in both modes, both opening orders, final reveal,
room guidance, adaptive hints, existing exit/resume and souvenir controls.
This is a developer inspection, not an unfamiliar participant's playtest.

## Findings addressed

- A stock portrait reaction suggested checking the table even when the player had
  already chosen the table first. Context now follows the last clue earned in the
  selected order, and order-dependent stock reactions are suppressed in the case.
- Separate questions had little visible narrative consequence. Vasily now states
  what the last clue ruled out or made promising, without revealing future clues.
- The complete ending paragraph would spoil the new reveal before it began. The
  heading now invites reconstruction; the explanation follows the revealed art.
- The old museum ending could repeat a starting-room help prompt after the player
  had finished elsewhere. Ending screens no longer give that misleading direction.
- Directions were buried alongside task text. A dedicated destination card gives
  room number/name, then what to find; the plan and unavailable-room recovery stay
  accessible. No unverified physical route is invented.
- Different wrong answers previously received the same first hint. Selected case
  answers now get an appropriate comparison instruction, with deeper help optional.

- The fresh Home map still opened a 22-level legacy route. New players now start
  the five-clue reference case; saved legacy progress and explicit choices are kept.
- The wide-screen reveal cropped its square artwork into a thin strip. The reveal
  now keeps the source aspect ratio within the shared reading/artwork widths.

## Evidence and limits

Full case tests cover original and objects-first order. New tests check earned
context, locked reveal, enlarged text on a 320-pixel screen, both languages and
reduced-motion replay. Existing detour tests check original checkpoint recovery;
wrong-answer tests check changing feedback and no reward before success.

A later observer should use `playtest-guided-adventure.md` and fill its blank results
sheet. No claims are made about children understanding the app, current room access,
actual exhibit placement or physical walking directions until those are tested.

## Browser walkthrough completed

A separate localhost QA origin was used so the user's normal preview progress
was untouched. The developer completed the Museum case in objects-first order,
tried an incorrect napkin answer, observed its tailored comparison hint, followed
room 249 then 254, combined the evidence and reached the reveal. After reloading,
the completed Museum reveal restored correctly and Home showed its own fresh
0-of-5 case despite the Museum discoveries already being earned.

The 390-pixel phone preview showed the clue reconstruction, full-proportion
artwork, caption, credit, narration/replay and souvenir controls without overlap.
Automated coverage separately checks 320-pixel enlarged-text/reduced-motion states.
This remains a desk inspection; it does not verify physical exhibit locations or
replace the later unfamiliar-teammate test requested by the user.
