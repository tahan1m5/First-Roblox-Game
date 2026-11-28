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
| Rojo build, static island packaging, and Lune inspection | The binary place includes the village spawn, persistent market floor, roads, bridges, and island generator. The test reads the actual baked CFrames and sizes, checks road and sidewalk joins, captures selected native voxel-write buffers, and verifies that a simulated write failure leaves standard avatar spawning enabled. |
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

### Private mobile terrain-refinement playtest

Start a fresh **Deploy to private Roblox test** run from the refinement commit on `main` after approval. Leave the previous game session before rejoining.

1. Start on Market Square and walk the centre and both sidewalks along the village streets. Check the south road down to the harbour and the first curved climb toward the Noble District.
2. Walk over both bridges, then follow the palace approach and Mage Ascent. Check ramp bends, bridge ends, plaza edges, and the transitions from pavement onto grass. Try them with the default avatar on touch controls.
3. Stop along the western coast and a southern inlet. Check cliff silhouettes, shade readability, foliage at normal camera distance, and any visible terrain tiles changing as you stream in.
4. With the owner account, check the Roblox Developer Console's server log after Terrain is ready. Record `Live terrain audit: … obstructions in … surface samples`. It raycasts the live native Terrain around every exported walking surface and logs coordinates for the first obstructions. Keep a screenshot and this line if any road still vanishes or blocks movement. Compare frame rate and loading against the previous private build on the same phone.

The automated artifact check uses real serialized parts and real voxel-writer input arrays. The live raycast audit and a mobile walkover are how we confirm Roblox's rendered Terrain, collision, and appearance.

## Staged environment art

Run `bash scripts/check.sh` to validate the mesh and texture catalog and inspect synthetic Rojo-built models with Lune. The bare island place still builds independently through `bash scripts/build.sh`. Artist source files stay outside the production project. The acceptance guide covers foliage cutouts, asset permissions, ground contact and frame time on a real private Roblox client. [Art intake and device tests](art/intake.md)
