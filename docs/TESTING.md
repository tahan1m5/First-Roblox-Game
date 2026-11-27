# Darling Kingdom testing

Run these checks from the repository root in Codex Cloud:

```bash
bash scripts/setup.sh
bash scripts/check.sh
python3 -m unittest discover -s tests -p test_publish_private.py
bash scripts/build.sh
```

| Check | What it demonstrates |
| --- | --- |
| StyLua and Selene | Luau formatting and static analysis |
| Luau analyzer, Luau CLI, and Lune | The portable typed test compiles and runs in both interpreters |
| Island layout and terrain tests | Nine non-overlapping districts, 29 lots, connected routes, carriage grades, intersection heights, bridge channels, terrain clearance, palace sightlines, voxel-write inputs, and generated part budget |
| Rojo build, static island packaging, and Lune inspection | The binary place includes the village spawn, persistent market floor, roads, bridges, and island generator. A simulated Terrain write failure confirms that standard avatar spawning stays enabled. |
| Python deployment tests | Private-target checks and publishing logic work against mocked Roblox responses |
| GitHub Actions validation | The hosted runner executes the same checks and uploads a build artifact |

## Device tests for a future private build

- **Traversal.** Spawn in the market. Follow the harbour, forest/church, tournament and Mage Hill routes. Check bridge approaches, road edges, intersections and turnaround loops for collision or unexpected drops. Check both palace viewpoints.
- **Phone.** Check launch, safe areas, touch controls, readability, and responsiveness on a representative low-end phone.
- **Tablet.** Check orientation changes, touch reach, UI reflow, and compatibility with a large viewport.
- **PC.** Check mouse, keyboard, resize behavior, and focus.
- **Experience settings.** Confirm phone, tablet, and computer support in Creator Dashboard before scheduling tests. Use the approved private target and test accounts.

Source and build checks run without contacting Roblox. Lune verifies the terrain inputs and generated part model. Roblox must execute the native terrain calls and validate spawn, streaming, collision, and frame rate. Device testing starts after authorization to publish a private build. [Private deployment guide](private-mobile-playtesting.md)

### Blank sky or missing terrain

Use the Roblox Developer Console's server log with the experience owner's account. The server logs `[Darling Kingdom] Island terrain ready` on completion. A failure reports the startup stage and tile coordinates. Capture that message and the published revision from the GitHub deployment summary for diagnosis.
