# ADR 0022 — Vasily's coaching, wardrobe goals and active-day rewards

- Status: implemented locally, pending human review
- Date: 2026-11-26

## Wardrobe economy

Prices and level requirements live in `content/expeditions/catalogue.json`. The API
and the bundled demo client read that catalogue. Existing purchases and balances
are preserved; a purchase replay is checked against its original subject rather than
the current price. PostgreSQL purchase transactions lock the account row, as adventure
rewards already do. A key belonging to another purchase or reward returns a conflict.

The first bow remains 10 coins. The other prices are scarf 30, top hat 60, beret 90,
detective cap 140, crown 200, astronaut helmet 280 and royal cape 360. Existing task
and calendar rewards and level requirements stay the same. This gives a first-task
purchase while making later outfits longer-term goals. These are initial design
values requiring playtesting, not measured engagement targets.

One new task plus its first daily bonus yields 10 coins; five distinct tasks in a day
yield 46 including the weekly goal, and fifteen yield 146 including the monthly goal.
Other existing activities can also earn coins. There is no mandatory waiting timer.

## Contextual coaching

The reference postcard case receives two optional reasoning steps per question.
They extend its existing response-specific feedback: inspect an area, compare the
observation, then check the proposed explanation against both clues. Home detail hunts
use the corresponding task's reasoning steps. Answers, task identities, prerequisites,
credits, facts and reveal order are preserved. No new museum fact is introduced.

Vasily's hint panel resets its disclosure when the question changes. Opening help
never writes progress, spends coins, awards a completion or reveals a later notebook
entry. It uses bundled RU/EN content and a cached outfit, with no model or network
dependency during a visit. The final artwork remains gated by the solved deduction.

Vasily also greets the player on the location screen and appears in a larger wardrobe
preview. Trying on an outfit changes only the preview; purchase and equip remain
explicit actions. The preview survives scrolling and resets on leaving the wardrobe.
Purchase/equip messages reflect successful responses for the current account.
Existing pixel assets, theme tokens and reduced-motion behavior are reused.

## Active days

An active day contains at least one validated adventure event, using Europe/Moscow
dates. Three distinct active days earn 30 XP / 8 coins, and seven earn 70 XP / 20 coins.
The days need not be consecutive and a break does not reset the count. Each lifetime
milestone uses a stable `active-days:<threshold>` award key in the append-only ledger.
The server serializes the account's reward calculation and reports confirmed milestone
thresholds in `active_day_rewards`.

The existing daily bonus still requires a completed task. Opening the app/calendar
does not create activity. Explicit/profile sync also accepts an empty event batch to
reconcile milestones earned from previously confirmed history. GET state is read-only.
This reuses the existing activity journal; there is no new table or device clock
anti-cheat mechanism. Existing accepted history can qualify after the update.

The demo client persists its awarded milestone set and applies the same values once.
The client records queued work locally; estimated milestones cannot become spendable
coins until the authoritative server/demo client accepts them. Account/generation
guards and serialized local writes continue to apply.

Profile shows the current week, today's bonus, total active days and the two milestones.
Confirmed and pending activity have different markers; milestone receipt comes from
the authoritative response. Weekly/monthly goals remain in the existing panel.

## Validation and limits

Backend tests cover conflicting keys, concurrent PostgreSQL purchases, distinct days,
gaps, replay and opening a calendar without completing a task. Widget tests cover
progressive coaching, safe fitting, pending rewards and narrow RU/EN layouts.
Content validation checks bilingual coaching and bounded, ordered milestone values.

Developer-rendered screenshots are visual QA, not participant testing. Pricing and
the visual changes still need feedback from the project team and intended audience.
An online AI assistant, quest administration, additional museum content and public
deployment are outside this change.
