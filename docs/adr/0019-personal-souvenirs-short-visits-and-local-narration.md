# 0019 — Personal souvenirs, short visits and local narration

Status: accepted

## Decision

1. A completed museum visit's existing postcard can be personalised with a
   favourite earned discovery, a 140-character caption and a paw/star/palace stamp.
   The browser exports the artwork boundary as a PNG, retaining artwork credit.
   Controls are outside the exported image. Native export remains explicitly
   unavailable until a native file destination is implemented. Editing is local,
   owner-scoped and does not mint another souvenir or reward.
2. Museum planning offers one discovery in one room or up to six tasks across
   rooms. Both use the normal introduction, checkpoint, ending and souvenir flow.
   Existing three-task saved plans remain valid. Home's one-discovery break reuses
   independent solo puzzles with a complete ending; it is reward-free practice and
   leaves the main story untouched. Walking times are not promised.
3. Selected sourced observation questions include Vasily's deliberately labelled
   wrong hunch. Answer validation is unchanged; correct answers cross out the
   hunch and replace it with the sourced explanation. Guesses are not facts.
4. Instructions and completed-level facts offer tap-to-read narration. Web Speech
   voices must report `localService == true` and match the selected language.
   No voice, unsupported platform or not-yet-loaded voices produce an explanation;
   no remote fallback or autoplay. Replacement, backgrounding, locale changes and
   disposal stop narration. Text remains visible. No new dependency is needed.
5. The room has three selectable frames and one pinned postcard. Only earned
   discoveries and the current owner's saved postcards can be selected. Moving a
   discovery clears its former frame. Clearing a display does not delete the item.
   Layout is persisted per owner and never touches XP, coins or story checkpoints.

## References

[MDN localService](https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesisVoice/localService)
and [getVoices](https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesis/getVoices).
