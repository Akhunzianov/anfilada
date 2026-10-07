# Hermitage 360° — private educational demo

Branch: `slice/5-panorama-geoguessr`, stacked on PR #8
(`slice/5-museum-geoguessr`). Merge the territory feature first; this PR does not
merge either branch automatically.

## Run and demonstrate

The six panorama atlases are bundled. A normal Flutter build requires no museum
request, preparation command, game server or account for this activity.

Home/Battles → Capture the Hermitage → Hermitage · 360°.

1. Choose Explore freely. Switch between the six rooms. Drag to turn, pinch or
   use the wheel to zoom, and look at the floor and ceiling. Arrow buttons and
   keyboard arrows offer the same navigation. Reset returns the source starting
   view. Immersive view fills the app viewport; close returns to the activity.
2. Start an expedition. Every room appears once in shuffled order. No timer
   competes with looking around. Pick a room on the plan or its named chip and
   confirm. Titles and direct official tour links appear only after the answer.
3. Compare the highlighted correct room and its visual landmarks. Continue through
   all six rounds, including the final reveal, then inspect the recap and replay.
4. Tap a recap room to inspect its panorama again. Return to expedition restores
   the results. Switching RU/EN uses bundled translations and requires no network.

Guesses and results are temporary local practice. There is no XP, coin award,
check-in or outbox write. Leaving the activity resets the expedition. The plan
and factual content retain their existing human-verification flags.

## Image rights and scope

On 2026-10-07 the human authorised using six official panoramas for this educational
project, then explicitly authorised storing them in the **private** GitHub repo.
The GitHub repository API confirmed `private: true`, `visibility: private` for
`Akhunzianov/anfilada-draft`. Earlier messages describing it as public were wrong.

The museum's [image usage policy](https://hermitagemuseum.org/about/image_usage_policy)
lists school/student projects as permitted educational uses without a separate
application. The [site conditions](https://hermitagemuseum.org/about/about_the_site)
also contain broader restrictions. This educational-use decision is not a grant
of an open redistribution licence, a museum partnership or a legal determination
that every subsequent use is permitted. Review rights before making the repo or
a compiled build public, upstreaming images to a public repo, or commercial use.

Copyright remains with the State Hermitage Museum and is displayed in the app.
Metadata in `content/panoramas/hermitage.json` records official node IDs, room
numbers, source starting angles and the face order. `app/assets/panoramas/
local-provenance.json` records source URLs, face resolutions and SHA-256 hashes.
No museum JavaScript, skin, analytics, hotspots or full-tour mirror is bundled.

## Rebuild the six atlases only if necessary

On Windows, from the repo root, after reviewing the educational-use conditions:

```powershell
./tools/prepare_local_panoramas.ps1 -DownloadForEducationalDemo
```

The opt-in command reads the official configuration and only the six listed nodes.
It validates room numbers, limits faces to 1024 px, downloads sequentially with
150 ms spacing, caches tiles under ignored `content/.cache/panoramas`, removes
tile overlaps, and packs six cube faces in front/right/back/left/up/down order.
It reuses completed atlases and cached tiles. There are no new Python/Flutter
dependencies; image packing uses Windows System.Drawing. CI never fetches museum
images. Normal team use needs neither this script nor System.Drawing.

## Boundaries and review focus

This is rotation within six authentic viewpoints, not walking between every point
in the official tour. No multiplayer or live-server feature was added. The GPU
shader supports spherical images and the bundled cube atlases; it requires a
working Flutter graphics backend. Missing images and shader failures have local
translated states. Decoded images/shaders are released when leaving the activity.
Review face orientation, seams, touch/scroll behaviour, preload disposal, final
round/replay and the documented image-use boundary. Native/device testing is
separate from the browser and Flutter tests run for this PR.
