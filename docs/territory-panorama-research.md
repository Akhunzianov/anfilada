# Official Hermitage panorama research

Checked 2026-10-07 for the territory-duel feature.

## Published conditions

- [Image Usage Policy](https://hermitagemuseum.org/about/image_usage_policy)
  expressly includes school/student projects among the educational uses of images
  of collection objects, buildings and halls that do not require a separate request.
  The same page describes additional permission for subsequent publication of
  academic/presentation material and for high-resolution/commercial uses.
- [About the site](https://hermitagemuseum.org/about/about_the_site) contains
  broader restrictions on reproducing and distributing site material.
- These pages do not provide an explicit open licence to redistribute the full
  panorama collection, JavaScript viewer or interface. A student-demo exception
  should not be treated as a blanket licence for a publicly redistributed tour.
  No permission request has been sent to the museum.

## Technical observations

The [official viewer](https://pano.hermitagemuseum.org/newpano/ru/main/) loads
Pano2VR JavaScript and a public `pano.xml?ts=16202025` configuration. The configuration
contained 801 viewpoints at the time of inspection. These are viewpoints, not a
verified count of distinct halls or evidence that every museum space is covered.
Images are multiresolution cubemap tiles rather than a single reusable spherical
JPEG. No image tiles or viewer scripts have been saved into this repository.

The HTML handles fragments such as `#node182` and also optional starting view
parameters. The skin renders `ggUserdata.title`, revealing the hall's name. Its
normal interface includes navigation. Embedding that full interface during an
identification round would reveal the answer. Cross-origin framing also does not
give the app control over the museum's interface.

No `X-Frame-Options` or `Content-Security-Policy` response header was present on the
viewer response checked. This is an observation about that response, not permission
to embed or a guarantee that framing will keep working. The viewer includes its
own third-party analytics. Opening an explicit external link avoids adding that
viewer and its scripts to the application's own game screen.

## Six verified direct links

| Room | Official title | Panorama |
|---|---|---|
| 195 | Гербовый зал | [node393](https://pano.hermitagemuseum.org/newpano/ru/main/#node393) |
| 197 | Военная галерея 1812 года | [node11](https://pano.hermitagemuseum.org/newpano/ru/main/#node11) |
| 198 | Георгиевский зал | [node398](https://pano.hermitagemuseum.org/newpano/ru/main/#node398) |
| 204 | Павильонный зал | [node182](https://pano.hermitagemuseum.org/newpano/ru/main/#node182) |
| 227 | Лоджии Рафаэля | [node22](https://pano.hermitagemuseum.org/newpano/ru/main/#node22) |
| 249 | Шатровый зал. Голландская живопись XVII в. | [node158](https://pano.hermitagemuseum.org/newpano/ru/main/#node158) |

These node IDs and titles were read directly from the official configuration.
The catalogue now records these as factual sources and panorama links; photograph
credits still point to their individual Commons file pages.

## Current implementation decision

Keep the offline round images as a small, attributed Commons selection, with the
user’s explicit approval to include the six files in the public draft repo.
Add an explicit official-panorama link after revealing a room, and in scouting.
Do not mirror the museum's panorama library, copy its viewer, hide its branding,
or silently replace an offline training activity with a network-only iframe.

A self-contained 360-degree guessing mode remains a possible follow-up, requiring
an appropriate panoramic image licence and a viewer integration. It is not
implemented by the current six-photo game.

## Approval state

The automatic approval review rejected the attempted six-photo Commons download
because it did not consider the user's tentative response an explicit decision
to rehost those files under `docs/agents/09-forbidden.md`. The rejected operation
did not run. No workaround or indirect download has been attempted. The user subsequently gave explicit approval ("разрешаю") on 2026-10-07.
The six licensed previews were then downloaded successfully, inspected and bundled
with attribution. No official museum panorama tiles or viewer code were mirrored.

## Subsequent 360° educational implementation

The next task explicitly authorised six official viewpoints for educational use.
The human then clarified that the repository is private and authorised storing
the prepared images there. GitHub's API confirmed private visibility on 2026-10-07;
the earlier public-repository assumption was incorrect. ADR 0011 and
panorama-demo.md record the new scope. Six cube atlases are now bundled; downloaded
source tiles remain in an ignored cache. No viewer code or tour-wide mirror is
included, and no open redistribution licence is claimed.
