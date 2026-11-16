# Vasily's after-level facts

Each of the 57 adventure task IDs has an explicit `fact_id`. Twenty short facts in
`content/expeditions/catalogue.json` connect to the artwork, room or activity just
solved. They are authored Russian/English content, not runtime-generated trivia.

On a solved level, Vasily presents the fact in an inline, collapsible speech panel.
There is no modal, timer, extra answer or reward. Next task remains available without
reading or closing it. Completed-level solutions and notebook practice can show the
same fact again without writing events or altering the review schedule.

The expandable source area names the museum or publisher and exposes its URL for
checking. Facts and sources are bundled, so reading is offline. All records retain
`verified: false` pending human content review; checking a web source is not a
substitute for the team's bilingual editorial review.

## Content maintenance

- Keep each fact short, tied to the assigned task, and written in Vasily's voice.
- Distinguish a general artistic technique from claims about a particular exhibit.
- When mentioning another work or museum, say so explicitly.
- Prefer museum collections, museum educational material and original documents.
- Record bilingual `title`, `text`, `source_title`, plus `source_url` and `verified`.
- Adding a level requires choosing an existing relevant fact or authoring a new one.
- Never award XP or coins for opening, collapsing or rereading a fact.

Sources checked for this addition include Rijksmuseum (Hals, Rembrandt, Dou and the
hidden Night Watch sketch), the State Hermitage's Peacock Clock contribution to
Google Arts & Culture, Getty's gilding and art-vocabulary publications, National
Gallery of Art educational resources, National Gallery of Greece's Heda catalogue,
and National Gallery London's Ter Brugghen catalogue. Each record stores its exact URL.
