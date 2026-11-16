# Pixel-art trial: first slice

The isolated experiment remains available for comparison; the main app now also uses the approved pixel direction. Build with
`flutter build web --release --no-web-resources-cdn --dart-define=PIXEL_TRIAL=true`
to start at `/pixel-lab`. A normal build still starts at the existing location page.
The trial can close back to that existing flow.

## What is implemented

- Welcome and sample quiz screens using the existing bilingual copy and an existing
  sourced quiz/painting. Museum artwork stays clear rather than being pixelated.
- A native 64 × 64 ginger Vasily, emerald cape and gold key, with integer scaling,
  unfiltered pixel edges and an editable palette in `pixel_art.dart`.
- Idle blinking and tail movement; correct answers switch to a smiling celebration,
  a short repeating hop and sparkle frames. Wrong answers have explicit feedback.
- A pixel palace backdrop and distinct framed controls; normal readable text.
- Reduced-motion and disabled ticker settings freeze the animation. Animations use
  no network calls, video, generated frames or new packages.
- Answers in the trial are temporary. They do not touch the story checkpoint, ledger,
  outbox or currency. Both location choices enter the same sample for comparison.

## Next slices, in the requested order

1. Review the first pixel welcome, mascot animations and quiz on phone and notebook.
2. Implemented: Your adventure is now a full-screen scrollable pixel level map. The first
   unfinished level opens its task; completed levels open their solution/discovery
   without awarding again or moving the current checkpoint. Later levels stay locked.
   Preserve museum-specific stories and saved progress.
3. Implemented: Vasily's foreground entrances and authored bilingual dialogue bubbles,
   including choice prompts. Avoid a mascot permanently occupying every task screen;
   dialogue should appear at meaningful story moments and respect reduced motion.
4. Expand story activities, embedding existing memory/spot/restoration/drawing tasks
   and then adding a small number of reusable mechanics with sourced content.

The current sprite is an initial art direction, not a finished animation library.
The interactive map is now implemented in the second slice; see `level-map.md`.
Native outfit variants (bow, crown, top hat) now follow the equipped item across
profile, wardrobe and dialogues. Shared cards, controls, headers, the location icons
and mascot stages use the pixel palette and hard borders in both themes. Paintings
and panoramas retain their original detail.

Vasily introduces the first level, offers optional help, and celebrates a discovery.
Declining an introduction leaves progress untouched; dismissing a discovery keeps
it available, while returning to the map advances without a second award. Entrances
and mascot animation are finite and respect reduced motion. Large text and narrow
screens keep the message scrollable and both choices reachable.

Walk cycles and additional task mechanics remain later work. Earlier rendered
assets remain available for comparison.

## Persistent navigation and screen responsibilities

After location selection, a shared pixel footer links Adventure, Pause and Profile,
including tasks, read-only solutions and standalone activities. The opening screen
retains just its two location choices. The footer returns to the selected museum
and location without resetting the checkpoint. Story titles, trails and level
progress appear only within Adventure; Pause and Profile contain no story summary.
Shared panels have hard borders and offset shadows; chips, menus, answer badges,
progress nodes and studio colour controls use square pixel styling. Paintings and
user-created drawings preserve their original shapes and detail.

## Focused tasks and stable navigation

Tasks omit the adventure trail and story badge. Answers reveal inline discoveries
with a Next task button; the player stays in the task screen instead of being sent
back through the map. Introductory and optional-help dialogues remain available.
The root navigation shell owns one persistent footer, outside child page transitions.
Pause and Profile fade within that shell. The top-right appearance control toggles
light/dark directly, and the wardrobe action uses the primary theme colour.
Pause and Profile animate Vasily in brief idle cycles separated by rests, freezing
when reduced motion is enabled or the route is inactive.

## Play location replaces Pause

The middle footer destination now opens Museum/Home choices and animated Vasily.
It has no Continue menu, story summary or activities catalogue. Both choices reuse
the opening screen’s selection logic, keeping each location’s checkpoint intact.
More activities (with existing explanatory info sheets) now lives in Profile,
including the offline/error state. The footer uses a location pin instead of pause
bars; the initial opening still presents only the two location choices.

Task screens use a top-left back arrow (and system back) to return to their own
adventure map, preserving the checkpoint. Play location is reached through its
footer destination rather than the task’s back action.

## Expressive idle animation

Vasily alternates looking around, a raised-paw wave and a small nod, with stepped
breathing, ear twitches, double blinks and an eight-pose tail swish. Short rests
between gestures keep the movement calm. Headwear follows the head; the bow follows
the body. Celebration hops are smaller with tall hats so they remain within the
sprite canvas. Animation stops with reduced motion, inactive routes or disabled
animation, including cancellation of pending idle cycles.
