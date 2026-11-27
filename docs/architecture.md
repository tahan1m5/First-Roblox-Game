# Project technical standards

Implement features only when requested. The folders establish ownership and replication boundaries for later work.

| Area | Standard for future work |
| --- | --- |
| Models, buildings and interiors | Start with Roblox primitives and built-in materials. Generate repeatable geometry from explicit inputs and keep reusable model definitions separate from runtime placement. Track any imported asset's source, rights, and Roblox ID. |
| Procedural world and terrain | Accept an explicit seed for reproducibility. Keep generation logic separate from code that instantiates terrain and models. Keep authoritative world changes on the server and budget work across frames. |
| Textures and lighting | Prefer Roblox-native materials and lighting controls. Store settings with their intended scope and give expensive effects low-quality alternatives. |
| VFX | Prefer bounded particle, beam and trail templates. Budget emission, lifetime, overdraw, and concurrent effects. Measure on a low-end target and clean up each effect after use. |
| Animation and audio | Track IDs and ownership. Reuse tracks and sounds where practical. Clean up tracks, sound instances, and event connections when their owner is removed. |
| UI and UX | Keep presentation client-side. Test small screens, touch, keyboard, and gamepad. Account for text scaling, legibility, contrast, and input feedback. |
| Multiplayer and security | Assume clients can send arbitrary inputs. Validate inputs and permissions on the server, rate limit requests, and keep authoritative state on the server. Inventory, progression, and currency updates belong to server systems. Keep secrets and private logic out of replicated storage. |
| Persistence | Separate persistence from gameplay, plan for schema versions, throttling and retries, and test with disposable data. Keep private player data out of logs and Git. |
| Performance | Measure frame time, memory, replication, and rendered instance count on representative desktop and mobile devices. Clean up instances, connections, tasks, and caches when ownership ends. |
| Code and tests | Prefer typed Luau, small modules, explicit ownership, and pure logic where practical. Use Lune for portable tests. Deploy privately and test on the Roblox mobile app for engine APIs, server/client behavior, and device checks. |

Rojo folder mappings control where code appears in Roblox. Use `.client.luau` for client scripts, `.server.luau` for server scripts, and `.luau` for ModuleScripts. Client-replicated folders are accessible to players. Use shared configuration for public values and put server-only settings in `src/server/Config/`.

## Private build readiness

- [ ] The scaffold is on GitHub and the selected Codex environment uses its branch.
- [ ] The cloud setup, standalone checks, and Monster City place build pass.
- [ ] A GitHub Actions run succeeds and its place artifact can be downloaded.
- [ ] The private deployment succeeds and the owner can join the place from a supported phone.
- [ ] The first gameplay task has explicit scope and acceptance criteria.

See the [current city architecture](TECHNICAL_ARCHITECTURE.md) and [verification checklist](TESTING.md).
