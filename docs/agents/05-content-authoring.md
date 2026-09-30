# 05 — Content authoring

Content is the project's real asset and its real bottleneck. The code can be written in
a few weeks; accurate bilingual material about a museum with hundreds of halls cannot.
Treat content with the same rigour as code.

## Principles

1. **Content is data, validated in CI.** YAML in `content/`, checked against the JSON
   Schema in `content/schema/`, loaded into Postgres by the seeder. Never hardcode
   content in Dart or Python.
2. **Bilingual or it does not merge.** Every user-visible string has `ru` and `en`.
   `tools/validate_content.py` fails the build on a missing one. Do not add a placeholder
   like `en: TODO` to get past the check — that is worse than failing, because it ships.
3. **Every fact is sourced.** Halls and exhibits carry a `source` URL. If you cannot
   source a date, an attribution or a hall number, leave it out and flag it. **A
   confidently wrong date in a quiz is the worst possible failure mode for an educational
   app** — it teaches users something false and it is the first thing a supervisor will
   catch.
4. **Never invent.** Not a hall number, not an inventory number, not an artist's dates,
   not a plausible-sounding exhibit. If it is not in a source you actually read, it does
   not go in.

## Source

The Hermitage's own online virtual visit publishes panoramas and descriptions for
effectively every hall. That is the primary source. Also acceptable: the museum's
collection catalogue pages.

Be polite when ingesting: rate-limit, cache to `content/.cache/` (gitignored), run the
ingest as a one-off and commit the *result*. CI must never fetch from their servers.
Reference images by URL; do not commit a mirror of their image library.

## File layout

```
content/
├── schema/
│   ├── course.schema.json
│   ├── hall.schema.json
│   └── exercise.schema.json
└── courses/
    └── hermitage/
        ├── dutch-golden-age/
        │   ├── course.yaml
        │   ├── halls.yaml
        │   └── exercises.yaml
        └── ...
```

## Localised string shape

Everywhere a user-visible string appears, it is an object:

```yaml
title:
  ru: "Голландский золотой век"
  en: "The Dutch Golden Age"
```

Never a bare string. The schema enforces this.

## The four activity types

These are a **closed set**. The app has one renderer per type. Authoring new exercises
of an existing type needs no code at all. Adding a fifth type is a feature with an ADR,
a Dart renderer, and a schema change — not a content task.

| `type` | What the user does | Required fields |
|---|---|---|
| `guess_year` | Drags a slider to estimate a year; scored by closeness | `answer_year`, `range_start`, `range_end` |
| `find_detail` | Sees a cropped detail, picks which work it came from | `detail_image`, `options[]`, `answer_index` |
| `attribution` | Given a work, picks artist / era / school | `image`, `options[]`, `answer_index` |
| `timeline_sort` | Orders 3–5 works chronologically | `items[]` each with `label` and `year` |

Scoring rules live in the backend (`services/activity.py`), not in content. Content
specifies the *question*, never the point value — otherwise reward balancing means
editing hundreds of files.

## Hall check-in questions

A physical check-in is proven by a question answerable only by looking at the room.
Good questions are about **countable, stable, visible** things: how many windows,
what colour is the ceiling, how many figures in the central painting.

Avoid: anything seasonal or temporary, anything about a single moveable object,
anything requiring a caption to be read at a specific distance, anything that changes
when the museum rotates a display. If the answer could be out of date next year, do not
use it — a broken check-in blocks a user from progressing and we have no way to hear
about it.

Provide 3–5 alternative questions per hall so the same user gets a different one on a
repeat visit, and so one stale question does not block the hall.

## Checklist before you call a content task done

- [ ] `uv run python tools/validate_content.py` passes
- [ ] Every user-visible string has both `ru` and `en`, written by someone who can
      read both — not machine-translated and left unreviewed
- [ ] Every hall and exhibit has a `source` URL you actually opened
- [ ] No invented facts; anything uncertain is flagged in your report, not guessed
- [ ] Check-in questions are stable, countable and have 3+ alternatives
- [ ] Exercise answers are correct — re-derive each one from the source, do not trust
      your own first pass
