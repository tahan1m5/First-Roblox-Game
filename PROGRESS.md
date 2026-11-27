# Project progress

## Phase 1 — Planning complete

- Preserved the pinned cloud toolchain, GitHub validation, and manual private Open Cloud deployment.
- Defined [game design](docs/GAME_DESIGN.md), [technical architecture](docs/TECHNICAL_ARCHITECTURE.md), [art](docs/ART_DIRECTION.md), [profile schema](docs/DATA_SCHEMA.md), [roadmap](docs/DEVELOPMENT_ROADMAP.md), and [test plan](docs/TESTING.md).

## Phase 2 — World foundation implemented

- Added Monster City with cobblestone roads and walkways, Moonwell Plaza, the arrivals arch, three named shop exteriors, crooked trees and wisp lamps.
- Added six mirrored 48×46 hotel pads, numbered markers, automatic server assignment, and FIFO overflow. Standard Roblox avatars use the neutral city spawn.
- Added a compact arrival card, native lighting and haze, and a configurable 20-minute server-synchronized day/night cycle.
- Passed standalone logic, city geometry, deployment contract, Rojo configuration and binary artifact checks. The cloud geometry preview uses the production city builder.
- Pending live verification includes joining the private place, spawn and multiplayer behavior, sign readability, daylight replication, controls, and performance on real phones. See the [mobile checklist](docs/TESTING.md#mobile-checklist).

Shop buildings are exteriors. Pads have no starter hotel yet. Ownership is session-scoped, with no saves, currency, restoration, building mode, guest simulation, reviews, staff, or premium products.

## Next after approval

**Phase 3.** Build a shared abandoned two-bedroom starter hotel on each plot. Give rooms, fixtures, and repair states stable identifiers so later persistence and restoration can use them. Check layout, identical starting conditions, and mobile navigation in the private build.
