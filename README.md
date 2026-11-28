# Darling Kingdom

Darling Kingdom is a historical romantic dark fantasy RPG for Roblox. The current build contains the island terrain, roads, bridges, district reservations, village spawn, and a small native Market Square art showcase. Detailed buildings, interiors, and gameplay are future phases. No external mesh upload is required for builds or private deployment.

## Start in Codex Cloud

From the repository root, run:

```bash
bash scripts/setup.sh
bash scripts/check.sh
python3 -m unittest discover -s tests -p test_publish_private.py
bash scripts/build.sh
```

Rojo builds the Darling Kingdom place at `build/First-Roblox-Game.rbxl`, the path shared by validation and private deployment. GitHub Actions runs validation on pushes and pull requests. Roblox deployment is a separate, manually triggered workflow.

## Project layout

| Path | Responsibility |
| --- | --- |
| `src/client/Input/`, `src/client/UI/` | Client input and presentation for phone, tablet, and PC |
| `src/server/Config/`, `src/server/Systems/` | Server-only settings and authoritative systems |
| `src/server/Persistence/`, `src/server/WorldGeneration/` | Boundaries for future saves and world assembly |
| `src/server/Utilities/` | Server-only helpers |
| `src/shared/Config/`, `src/shared/Utilities/` | Client-safe configuration and shared Luau |
| `src/assets/` | Roblox-native models, animations, audio, and effects when needed |
| `tests/`, `scripts/`, `.github/workflows/` | Local checks, Rojo build, CI, and private deployment |

The checked-in folder placeholders keep the Rojo mappings ready as source is added.

- [Darling Kingdom browser world editor](editor/README.md)
- [Island coordinates and generated map](docs/ISLAND_LAYOUT.md)
- [Build and privately playtest the native Market Square showcase](docs/art/market-playtest.md)
- [Environment art collection, palette and specimen sheet](docs/art/README.md)
- [Finding, inspecting and privately testing art assets from the cloud](docs/art/intake.md)
- [Creative direction](docs/GAME_DESIGN.md)
- [Technical architecture and device support](docs/architecture.md)
- [Cloud development guide](docs/development.md)
- [Testing checklist](docs/TESTING.md)
- [Private deployment guide](docs/private-mobile-playtesting.md)
