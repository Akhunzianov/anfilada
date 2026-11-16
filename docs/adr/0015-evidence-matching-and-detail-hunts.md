# 0015 — More observation and solo puzzle mechanics

Status: accepted, 2026-11-09.

Add three data-driven adventure kinds to the closed renderer set:

- `evidence`: a question with several correct options. The complete distinct set
  must match `questions[0].answers`; selecting everything or an incomplete subset
  earns nothing. Museum versions never show artwork previews. Home versions may
  reference an existing credited `picture_quest_id`.
- `match`: two equally sized card lists and a bijective `solution` mapping left
  indices to right indices. Text and existing paintings can be cards. Wrong pairs
  remain playable; completed pairs and their progress are saved.
- `inspect`: a solo hunt for several details in an existing painting. Each target
  has a bilingual label/hint and a normalized [left, top, right, bottom] rectangle.
  Touch, mouse and keyboard/precision controls share the same hit checks. Events
  submit integer x/y pairs in thousandths of the image dimensions; both clients and
  server check every coordinate against its target, not a claim that a hunt was done.

Content validation checks image references, bijections, answer sets, translations
and target bounds. Sources remain attached and `verified: false` remains visible
until human verification. No generated images represent museum evidence.

Eight museum tasks extend the catalogue to the Armorial Hall (195), St George Hall
(198) and Willem Kalf's *Dessert* in 249. A fourth interest route links 195/198/204.
Room numbers and visible architecture come from the museum's panorama catalogue;
painting details use the Hermitage and Metropolitan Museum collection publications.
These are curated routes, not live navigation or closure data.

Seven solo home tasks add three multi-detail hunts, three matching puzzles and an
evidence puzzle. The home chapter advances to version 4: completed version 3 resumes
at its old ending (step 16), and version 2 at step 10. Partial puzzle state is kept.
Daily task IDs are saved when a daily adventure is selected, so future content additions
cannot replace an ongoing puzzle. Existing unpinned daily checkpoints retain their
original three-task selection. Stable task IDs preserve one-time reward semantics.
