# Pixel typography and companion motion

Handjet is bundled under the SIL Open Font License for pixel headings, navigation
and companion captions. Its Cyrillic and Latin coverage is checked locally;
Rubik is the reading face for questions, answers and longer explanations.
No font request is needed while playing offline.

Interactive Vasily placements (Play location, Profile and his room) pace in a bounded
stage. Walking alternates with quiet pauses. Hover stops the patrol, and tapping or
keyboard activation interrupts it with the existing wave, purr or wink and a pixel
heart/sparkle. The patrol takes eight seconds with an eight-second rest;
its leg frames follow distance travelled, and its pose only walks while translating.
There is no extra sideways body wobble; paw lifts are limited to one sprite pixel. Outfits remain equipped. The stage reserves all movement space: the cat
never floats over answers or navigation. Reduced motion disables displacement and
animated frames. Leaving a screen cancels its timers.

Shared story frames have sparse, non-interactive margin sparkles, animated in short
bursts with longer pauses. They do not intercept taps or contribute accessibility
announcements. Motion is disabled by the system preference and inactive ticker mode.

The account/leaderboard branch has been integrated with Flutter 3.50 and its standalone
Material UI packages. The leaderboard and recovery routes use the shared fade page
transition, keeping the footer stationary. Rankings still require a real account,
server-confirmed XP, an available backend and Redis; local demo rewards are not rankings.

Phone layouts use 16-pixel page margins and smaller display headings; desktop
layouts retain their wider spacing. Location artwork scales down on phones. The
footer uses compact pixel labels and buttons with at least 48-pixel touch targets.
Questions and answers use Rubik rather than the display face. The short companion
hint keeps the location header from growing into a narrow text column.

`phone_polish_test.dart` loads the actual bundled fonts, checks 320- and 390-pixel
phone widths with enlarged text in both languages, and verifies that the opening
choices are reachable and the footer stays in place across destinations.

The visual phone walkthrough found further visibility issues: the museum planner
squeezed introductory text beside a large cat; arrival directions obscured the actual
question; completion facts pushed the next-task action off screen. The planner now
places its explanation below the header, arrived-room directions are expandable below
the question, and Next task is fixed above the footer on solved tasks. Phone Profile
and wardrobe companions reserve less height, the wardrobe has an explicit back action,
and answer/action buttons use the reading font with 48-pixel minimum touch targets.

Visual review covers the opening choices, location selection, museum planner, adventure
map, observation task, completion feedback, Profile and wardrobe in the browser's phone
viewport. This is a developer review, not a physical-device or participant usability
study. It does not establish that every optional activity or every puzzle is flawless.

Case reminders and collected-clue summaries follow the current task, so they do not
push a new question below the fold. Primary and answer buttons use Rubik; decorative
headings and navigation retain Handjet. The final browser review uses 390×844 and
320×640 viewports, with a separate preview origin for disposable test progress.

Each new task gets a fresh scroll view keyed by story and step, preventing advancement
from restoring the feedback's scroll offset. The guided-layout regression verifies
both the fixed Next task action and that the following task heading is hit-testable.
