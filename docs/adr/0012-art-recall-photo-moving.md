# ADR 0012 — Art recall, photo quests and panorama movement

Status: draft implementation for review, 2026-10-10.

The requested features span profile, visit persistence, review, studio, quests and
panoramas; the user explicitly approved edits across these areas.

Drawing recall is a separate practice mode available from Review. Its references
come only from the existing review deck of visited rooms. Hiding the reference
supports recall without changing the spaced repetition schedule. Each reference
has its own bounded drawing saved in the existing owner-partitioned Drift studio
table, marked as a draft so it does not appear in the studio gallery.

Drawing comparison uses RGB grids and horizontal edges. Photo quests use normalized
local luminance contrast with small alignment shifts, calculated locally. Percentages describe visual similarity, not artistic quality, identity
probability or semantic recognition. Photo completion requires a minimum score
and separation from other bundled paintings. Lighting, perspective and framing
can produce false negatives or false positives; thresholds require real museum
photo validation. A cropped, glare-affected Hermitage photograph by Gzen92
(CC BY-SA 4.0, source recorded beside the test fixture) is one regression case;
it does not establish general recognition accuracy. No XP, currency or physical check-in is granted by this method.

Photo input uses browser file input with optional camera capture, and the Android
camera/document intents through a MethodChannel. Photos stay in memory; Android
camera output uses a temporary cache file deleted after reading. Only successful
best scores are retained per owner. No external recognition service or package
is added. Other native platforms show an unsupported message.

Demo state and unsent outbox events use the already-installed SharedPreferences.
Production XP and coins continue to come from the server. Persisted idempotency
results prevent double awards in the local demo. Review, mission and studio data
remain in Drift. An expedition keeps its shuffled deck and immutable guesses.
Drawings, partial mission steps and expedition resumes remain on this device.
Authenticated users additionally synchronize best photo/copy scores, completed
missions and explored panorama halls using an owner-partitioned durable journal.
Events have UUID idempotency keys; the server validates targets, stores append-only
events per user and returns maxima. These practice records never award XP/coins.
Synchronization runs on sign-in and explicit profile action; completing museum
activities only writes locally. Existing visit/answer outboxes remain separate.

Photo hunt descriptions are bilingual content fields. The selection and task screens
show only the description and hall hint; reference assets are decoded internally
for comparison and crop proportions. The player never sees the answer image.

Moving hotspots and room titles are copied from the official pano.xml. The local
catalogue contains 23 viewpoints across 11 rooms, with connected segments in
195–198, 247–250 and 260. Rooms 204 and 227 remain isolated. No passage is invented.
Additional offline atlases and provenance are prepared by the existing script.
These museum assets remain restricted to the private educational project.
Exploration marks are virtual visits, never physical check-ins. Expedition scoring
refers to its starting room even after movement. Any viewpoint of that room is a
valid map answer. The territory battle retains its original six-room catalogue.

Course progress combines physical hall visits, existing quests and photo hunts;
Continue chooses an unfinished quest, photo hunt, map or review as appropriate.

The backend adds one progress-event table and authenticated REST endpoints.
Local development uses existing create_all; production requires a reviewed schema
migration when the repository's migration infrastructure is introduced. No new
package, external recognition service or ledger award is added.
