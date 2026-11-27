# Verification and private mobile playtest

## Checks in Codex Cloud

From the project root:

```bash
bash scripts/setup.sh
bash scripts/check.sh
python3 -m unittest discover -s tests -p test_publish_private.py
bash scripts/build.sh
```

| Check | Evidence |
| --- | --- |
| StyLua and Selene | Checked source and test formatting, parsed Roblox Luau, and reported no lint errors or warnings. |
| Luau analyzer and runtimes | Type-checked portable tests. Luau CLI and Lune exercised six-way slot assignment, waitlist promotion, freeing slots, paired coordinates, twilight and 20-minute clock wrap. |
| Native city generator in Lune | Instantiated the production builder's geometry, checked the required landmarks, equal lot size/access, anchored props and caps. Measured 358 anchored parts and four shadow-free local lights. This is a content count. |
| Rojo and place inspection | Generated the source map and binary. Lune decoded the build and verified the spawn position, streaming, atmosphere, and Roblox script/module mappings. |
| Publishing contract | Five credential-free tests cover safety checks, multipart arguments, asynchronous publication status, and keeping credentials out of command args and untrusted error bodies out of logs. |

The cloud checks establish artifact structure and exercise portable modules. Engine scheduling, spawn behavior, replication, controls, look, and device performance need a live Roblox client. A production Roblox runtime result is still pending.

## Deploy for private testing

1. Commit and push the Phase 1–2 changes to `main` using the normal Git workflow. The manual deployment accepts `main`.
2. If this is your first deployment, follow the [private mobile setup guide](private-mobile-playtesting.md) to configure your existing private experience, its start-place and universe IDs, and the scoped GitHub environment secret.
3. On GitHub open **Actions → Deploy to private Roblox test → Run workflow**. Select **main**, check **I confirmed this is the private test experience**, and click **Run workflow**.
4. After success, use **Summary → Open on Roblox** on a phone with the owner or approved tester account. The experience stays private. Check the version in Creator Dashboard if the app rejoins an older server.

## Mobile checklist

- [ ] On a lower-end phone, join twice. Confirm Roblox puts the character on the arrivals pavement with standard movement and touch camera controls.
- [ ] Check the top card on smaller phones and tablets. Rotate the device, open and close the Roblox menu, and check that the card and sign text stay readable and clear of system UI.
- [ ] Walk to Moonwell Plaza and each shop. Confirm the paths and wayfinding are easy to follow. Try the city edge and plot entrances for collision gaps, invisible obstacles, or falls.
- [ ] Invite eligible private testers. Join with six accounts, confirm unique plot IDs and signs match the HUD. Reset one avatar and verify ownership survives. If the Roblox player cap permits another connection, join a seventh, confirm the queue notice, and verify assignment when an owner leaves.
- [ ] Observe daylight, dusk, night and sunrise over 20 minutes. Verify two phones in the same server see the same transitions and dark paths stay readable.
- [ ] With Roblox performance stats if available, record phone model, graphics level, approximate join time, typical and worst FPS, and stalls along a complete walking loop. Repeat with concurrent players. Use 30 FPS during ordinary traversal as an initial comfort target and investigate misses before adding heavier art or NPCs.
- [ ] On PC, check keyboard, mouse, and standard camera if a tester has a supported Roblox client. Keep the developer laptop browser-only.
- [ ] Verify an account without private test access cannot join. Keep the experience off the public audience.

## Later validation gates

Add authorization and malformed-input checks with the first property mutation. Verify essential facility paths with furniture placement. Test patience clocks, checkout idempotence and bounded monster damage before enabling guest earnings. Test throttling, failed loads, overlapping sessions, autosave, departure, and shutdown before enabling persistence. Measure a full six-plot scene as guests and UI are added.
