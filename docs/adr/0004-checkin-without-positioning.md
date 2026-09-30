# ADR 0004 — Knowledge-proof hall check-in; virtual visiting as a first-class mode

- Status: accepted
- Date: 2026-09-30

## Context

We need to know a user visited a hall. There is no usable indoor GPS; BLE beacons need
hardware and a museum partnership we will not get; Wi-Fi fingerprinting is unreliable and
high-effort. Separately, the museum publishes panoramas and exhibit text for essentially
every hall online, so any check-in is in principle answerable from home.

## Decision

A hall is checked in by answering a **knowledge-proof question** — something countable
and stable that is only visible in the room ("how many windows are on the far wall").
Each hall carries 3–5 alternatives so a repeat visitor gets a different one and a single
stale question cannot block progression.

We do **not** build anti-cheat. Instead, **virtual visiting is a legitimate mode** that
awards reduced XP and no "was there" badge. Physical visiting is rewarded more.

## Rationale

Zero infrastructure, no partnership needed, and it makes users look at the room, which is
the educational point. Accepting rather than policing remote play removes an entire
category of work that we could not win anyway, and turns it into a feature that also lets
us demo the whole app without anyone travelling to the museum — valuable given a graded
demo every 2–3 weeks.

## Consequences

- Content authoring must produce stable, countable questions. See `docs/agents/05-content-authoring.md`.
- Reward values differ by visit mode, encoded in `services/ledger.py`.
- Do not accept proposals to add positioning or anti-cheat without superseding this ADR.
