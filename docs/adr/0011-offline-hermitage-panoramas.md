# ADR 0011 — Offline 360° Hermitage practice

Status: accepted for the private educational project, 2026-10-07.

## Context

The six-photo territory activity in ADR 0010 does not let players look around.
The user requested actual 360° museum guessing without access to game servers.
The official viewer shows room titles and includes network scripts/analytics,
so embedding it would reveal answers and make offline play impossible.

## Decision

Use a small, explicitly human-approved set of six official viewpoints, packaged
as cube atlases in the private educational repository. The repository's private
visibility was checked through GitHub's API. Source/copyright/educational-use
boundaries are retained, not replaced by a fictional Creative Commons licence.
Public redistribution needs a separate rights review; see panorama-demo.md.

Render locally with a Flutter FragmentProgram and CustomPainter. The shader maps
camera rays onto equirectangular images or the six cube faces. It clamps sampling
to texel centres inside each face so filtering does not mix unrelated atlas edges.
No new dependency, web iframe, museum viewer code or in-game network call is added.
The framework compiles the shader for the graphics backend, including web.

An offline single-player expedition visits each room once in shuffled order,
records one immutable guess per room, reveals the answer after confirmation,
and provides recap/replay/free exploration. There is no timer, persistence or
progression award. Room selection and map rendering reuse the territory feature.
Images preload before starting; owned image/shader resources are disposed on exit.

## Consequences

- About 4.9 MB of compressed panorama assets; 625 px cube faces for five rooms and
  924 px for room 249. Resolution is bounded for the demo, not high-resolution art.
- The preparation script is opt-in, Windows-only, cached, sequential and limited
  to six nodes. CI validates metadata and hashes and never downloads the images.
- Existing classic/territory battles, backend, ledger, SRS and studio are unchanged.
- Additive shared edits: router, bundled-content getter/export, shader/asset
  declarations, RU/EN keys, territory hub entry, content CI and demo documentation.
- Tests cover camera constraints, actual shader pixel output for both projections,
  cube ceiling/floor, full narrow/wide expedition, final reveal, replay and a
  missing pack. Native rendering/performance still need real-device verification.
