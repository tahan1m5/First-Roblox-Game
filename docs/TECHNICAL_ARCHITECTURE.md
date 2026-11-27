# Technical architecture

Use the [cloud development standards](architecture.md) and the checked-in Rojo and private Actions workflows. Run heavy development tasks in Codex Cloud. Use the Roblox mobile app to validate actual engine behavior.

## Implemented world foundation

| Component | Owner | Responsibility |
| --- | --- | --- |
| `default.project.json` | Build and engine | Maps source, enables workspace streaming, sets the arrival SpawnLocation and atmospheric haze. The engine handles standard avatars, movement, and respawning. |
| `server/Config/CityConfig` | Server | Plot count, coordinates and dimensions, arrival reference, day length and starting hour. |
| `server/WorldGeneration/CityBuilder` | Server on startup | Builds native, anchored city geometry once and returns marker references. It attaches the completed city model to Workspace. Constructors are injectable so Lune tests the production geometry generator. |
| `server/Systems/PlotRegistry` | Server | Allocates slots by UserId, queues overflow arrivals, releases departing owners, and promotes the next connected waiter. It has no engine or data-store dependency. |
| `server/Systems/PlotService` | Server | Binds player lifetime events to the registry. Updates plot signs, model metadata, and player attributes. Slot assignment survives character death within the server session. |
| `server/Systems/CityClock` and `MonsterCity.server` | Server | Use a monotonic elapsed clock to derive a wrapped 24-hour time. Publish `Lighting.TimeOfDay` and ambient settings once per second. `TimeOfDay` replicates, while Roblox marks `ClockTime` as derived and non-replicated. |
| `client/UI/ArrivalNotice.client` | Client | Displays plot number and crossing from server-assigned attributes. Standard Roblox camera and controls remain active. |

The single neutral SpawnLocation sends every player and respawn to City Arrivals. Walking routes point to numbered plots. The six 48×46-stud pads are mirrored across the main road. An overflow player uses the same arrival area while waiting. This is a six-plot capacity, independent of the Roblox experience's configured server player cap. The plot marker's replicated `OwnerUserId` is presentation metadata. Future property authorization must read the owning server service.

## Boundaries for later phases

| Service | Responsibility and interface |
| --- | --- |
| Property and room state | Resolves an owned property by UserId and room/fixture by stable ID. Tracks build bounds and essential facility clearance. Combines default room templates with the player's saved state. |
| Cleaning and repair | Server validates ownership or helper permission, tool/job match, reach, timing, and target state. Server measures cumulative progress and delivers a bounded completion result. |
| Building and catalog | Shared catalog supplies display info. Server owns prices, unlock rules, inventory, placement grid/collision and reachability checks, and purchase/sell/move/undo mutations. Work with stable item IDs and bounded edit history. |
| Economy and progression | Own explicit credit and debit reasons, XP, achievements, and unlocks. Validate integer amounts and balance before applying a single within-profile mutation. |
| Guest simulation | Scheduler and state machine own arrival, room reservation, requests, review, and checkout. Budget agents and pathfinding, and clean up timed work and instances on departure. |
| Reputation and incidents | Pure scoring and review selection use a completed stay snapshot. Cap incidents per stay and use recoverable property states. Visitor review records stay separate. |
| Staff, visitors, and offline | Staff schedules use server-owned activity rules. Visitor permissions use stable UserIds and approved actions. Offline earnings use server time and a single persisted claim transaction. |
| Profile persistence | Sole storage adaptor for loading, migrations, session leases, revisioned saves, and shutdown. Keep DataStore access out of gameplay modules. [Data model](DATA_SCHEMA.md) |
| Client UI and camera | Render projections of server state and send player intent. Construction previews are local. The server recomputes validity before committing a change. |

Later remotes should use explicit bounded payloads, per-player/per-action rate limits, and stable server-issued IDs. Validate finite numbers, enum values, distance, scene ownership, permissions, current state, and affordability before mutation. Treat client names, positions, prices, balances, timestamps, and success flags as untrusted. Route purchase receipts through the server only after approval of real products. Phase 2 uses engine replication and has no custom remotes, currencies, shops, or storage calls.

## Low-end budget

A compact streamed district, native primitive parts, short sightlines, and four local lights without shadows bound the foundation's cost. Avoid per-frame server jobs and particle emitters on street props. The geometry check enforces ceilings of 500 parts and eight local lights for this phase. Roblox mobile runtime measurements drive the next art budget. When NPCs arrive, batch needs checks, cap simultaneously active guests per server, use short on-demand paths, and avoid replicating private profiles or NPC state that players cannot see.
