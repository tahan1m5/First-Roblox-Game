# First Roblox Game

Phase 1 provides a cloud-first toolchain and an empty Roblox place. You can edit files, run checks, and build a place in Codex Cloud with no developer tools installed on your laptop.

## Start in Codex Cloud

Select `tahan1m5/First-Roblox-Game` and the branch containing these files. Use an x86-64 Linux environment. From the repository root, run:

```bash
bash scripts/setup.sh
bash scripts/check.sh
bash scripts/build.sh
```

The validated place is written to `build/First-Roblox-Game.rbxl`. For engine testing, [deploy privately and play on your phone](docs/private-mobile-playtesting.md). Read the [cloud development guide](docs/development.md) for setup settings, Git, CI artifacts, and troubleshooting.

## Directory layout

| Path | Purpose |
| --- | --- |
| `src/client/` | Client entry points under `StarterPlayerScripts.Client` |
| `src/client/UI/` | Future interface, input, accessibility, and presentation code |
| `src/server/` | Server entry points under `ServerScriptService.Server` |
| `src/server/Config/` | Server-only configuration and tuning |
| `src/server/Systems/` | Future gameplay, persistence and multiplayer systems |
| `src/server/WorldGeneration/` | Future terrain, buildings, interiors and generation modules |
| `src/server/Utilities/` | Server-only helpers |
| `src/shared/` | Shared code under `ReplicatedStorage.Shared` |
| `src/shared/Config/` | Public configuration replicated to clients |
| `src/shared/Utilities/` | Pure helpers and shared types |
| `src/assets/` | Shared asset definitions under `ReplicatedStorage.Assets` |
| `src/assets/Models/` | Future models and visual building blocks |
| `src/assets/VFX/` | Future particle, beam, trail, and other effect templates |
| `src/assets/SFX/` | Future sound effect and music references |
| `src/assets/Animations/` | Future animation references |
| `tests/` | Standalone Luau and place-file checks |
| `scripts/` | Tool installation, activation, checks, and builds |
| `docs/` | Development guide and technical standards |
| `.github/workflows/` | Automated validation, place artifacts, and manual private deployment |
| `build/` | Generated places, ignored by Git |

`default.project.json` maps these folders to Roblox services. Workspace and Lighting are present in the place for future work. Empty source directories use `.gitkeep` so Git records their layout. The [technical standards](docs/architecture.md) explain how to add features when Phase 2 begins.
