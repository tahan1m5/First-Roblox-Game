# Darling Kingdom technical architecture

Rojo maps `src/client` to `StarterPlayerScripts.Client`, `src/server` to `ServerScriptService.Server`, and `src/shared` and `src/assets` to `ReplicatedStorage.Shared` and `ReplicatedStorage.Assets`. Workspace enables Roblox instance streaming. The build packages static island geometry and the native Market Square from `scripts/market-showcase.luau`. The staged external art library stays outside the production Rojo tree and is not needed by validation or deployment. The market spawn floor stays available while the server generates native Terrain from the deterministic layout, starting around the village. Standard Roblox spawning is independent of Terrain generation. Layout, road geometry, Terrain, and modular parts have separate responsibilities. [Island coordinates](ISLAND_LAYOUT.md)

| Boundary | Role |
| --- | --- |
| Client input and UI | Translate touch, keyboard, and mouse into common actions. Keep presentation modules independent of authoritative state. |
| Server systems and configuration | Own state changes, rules, and permission checks. Validate client requests against current server state before applying them. |
| Persistence | Keep storage and migrations behind a server-only interface when saves are introduced. |
| World generation | Keep any future world assembly and spawning logic grouped on the server. |
| Shared modules and assets | Share public data and pure helpers. Keep sensitive settings and implementation details on the server. |

## Device support

- Preserve Roblox's standard controls as the baseline. Future actions should be available on touch and keyboard/mouse, with no hover-only or precision-pointer requirements for essential interactions.
- Respect screen insets and support portrait and landscape layouts where appropriate. Check small phones, wide tablets, and desktop windows for text size, legible focus, and comfortable touch targets.
- Keep asset and effects budgets conservative. Prefer native materials and reusable assets. Confirm streaming behavior and measure frame rate, memory, and join time on a representative low-end phone before increasing visual complexity.

Run formatting, lint, standalone tests, and the Rojo build in Codex Cloud. Roblox runtime and device behavior require a private playtest. [Cloud development](development.md) · [Testing](TESTING.md)
