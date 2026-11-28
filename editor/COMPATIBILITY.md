# Compatibility and verification

**Build verified** means that the tested feature passed browser or serialized Roblox build checks. **Engine unverified** means it still needs a private Roblox playtest. Browser walking and lighting use approximations of Roblox behaviour.

| Area | Status | Coverage |
| --- | --- | --- |
| Existing island | Build verified | Snapshot reads the native geometry from the baked RBXL. The browser terrain samples the same height and clearance functions, with its own visual resolution and level of detail. |
| Edit, save, reopen, release-safe export | Build verified | Stable IDs, partial edits, multiple selection, gizmos, grouping of new parts, snapping, keyboard controls, undo, redo, recovery, project backups and baseline comparison. |
| Existing content preservation | Build verified | The bridge edits only permitted Market Square Part fields. Existing Lua source, replicated assets, spawn and streaming are checked after serialization. Existing binary place contents stay in the native place. The browser snapshots only editor-supported properties. |
| Native parts, materials and kits | Build verified | Native Roblox parts, arches, columns, roofs, steps, fences, parapets, paving and landscape kits. Native Part fields, group hierarchy, tags and primitive attributes round trip through Rojo. |
| External model import | Build verified for bounded native RBXMX | Browser file, drop or CORS-enabled HTTPS URL. Native colour and materials. The test exercises local import and verifies generated Roblox objects and metadata. Live third-party URL downloads are unverified. |
| Meshes, textures and audio | Blocked for this release | GLB/GLTF, FBX, OBJ, binary RBXM, image and audio uploads, Creator Store retrieval, PBR maps, decals, variants, asset-ID references, moderation and permission checks. These need a separate authorized owner-side pipeline. |
| Lighting and filters | Build verified, engine unverified | 11 presets and native time, brightness, exposure, ambient colours, Atmosphere haze and density, ColorCorrectionEffect and BloomEffect. Bloom is exported for Roblox. Browser tint, light, haze, contrast and saturation approximate the chosen look. |
| Extended effects | Deferred | Depth of field, sun rays, skyboxes, clouds, weather, moving day cycles, light emitter editing and particle tools. |
| Landscaping | Native output supported | Terrain viewing, native paving kits and planting brush. Terrain sculpt, water edits, and voxel paint remain deferred until edited terrain can be round tripped and checked against road protection. |
| Gameplay | Engine unverified / deferred | Browser first and third person, keyboard walking, jumping, pause and reset use simplified local collision. Existing Roblox spawn is preserved. NPCs, quests, Luau editor, runtime behavior editing and Roblox UI are outside this version. |
| Workflow and hosting | Build verified; hosted page unverified | Branch-based file submission and read-only CI. Standalone HTML. Opt-in public Pages workflow uploads only the generic editor. The private deployment workflow accepts an explicitly approved main-branch changes file. A live deployment of an editor build is unverified. |
| Performance | Measured in cloud Chromium | Low mode by default, batched instancing, frustum culling, distance-based terrain detail, idle rendering, render resolution presets, configurable shadows, resource disposal and renderer stats. Device benchmarking is still required. |

## Data format and build boundaries

Version 1 has three file types. A `darling-snapshot` contains a SHA-256 signature of the supported geometry and baseline lighting, hierarchy, part fields and terrain samples. Generated source IDs use escaped names and sibling ordinals. Added nodes use UUIDs. World positions and sizes use studs. Rotations are 3 × 3 right-handed matrices in Roblox axis order. The format does not contain executable code.

A `darling-changes` file contains the baseline ID, an update map, removals, added native nodes, and optional native lighting. A `darling-project` file bundles both for offline reopening. Photos, source scripts, credentials and raw asset downloads are outside the project format. A matching current build can accept change files from the same supported geometry signature even if unrelated scripts have changed.

The cloud build regenerates the authoritative snapshot and validates the patch against it. It patches the baked place with Lune and emits standalone new objects as Rojo-readable XML. It rebuilds that XML with Rojo and verifies the resulting instances. The ordinary game build is unchanged. The private workflow can rebuild an optional changes file that was reviewed and merged to main.

## Security review

- The browser contains no auth flow, GitHub token, Roblox key, cookie request, upload API, asset proxy, analytics, or auto-deployment. World files are opened through user selection and saved in IndexedDB on the current browser origin. The standalone file uses a script hash and restricts network connects to HTTPS.
- The native RBXMX importer rejects document types, entities, unsupported classes and executable descendants. It builds a new native data tree through an allowlist. Explicit custom material variants, serialized attributes, tags, and physical overrides in imported models are rejected. Studio-specific editor metadata and references are not copied.
- The JavaScript validator checks bounded file size, object counts, tree depth, finite numeric values, enum membership and proper rotations. The cloud renderer independently enforces the set of editable source IDs before changing a part. CI permits only named submissions and uses read-only repository access.
- Production dependencies are locked in `package-lock.json`. Three.js and Vite use MIT licences, and TypeScript and Playwright use Apache 2.0. Browser execution uses Three.js from the local bundle. Package installers and Playwright browser downloads run in the cloud.
- Use snapshots and review builds from Codex Cloud. Pages serves only generated static editor files. A project JSON could include private layout or new work. Share the changes file only with authorized reviewers.

## Benchmark and test results

The Playwright case opened a 3,917-object Darling Kingdom snapshot in Chromium 156 at 1440 × 920 and worked through real edits, a native XML import, save, recovery, export and play preview. The Low profile used a 75% render scale with shadows off. A representative 3,938-object Market Square walk sample measured 12 FPS, 74 draw calls, 30,034 rendered triangles and about 30 MB of reported JavaScript heap. The cloud test used SwiftShader software rendering. The heap reading excludes Chromium process and graphics memory, and the frame rate does not predict performance on the target laptop.

Four world data unit tests, two Chromium end-to-end tests, eleven existing Python tests and the existing Luau checks passed in the cloud. The exported changes rebuilt into a valid RBXL review place and the new object XML rebuilt through Rojo. The standalone browser case blocked network requests. The managed browser blocked direct file navigation, so the test read the same HTML through an intercepted local page. The audit of the pinned npm dependencies reported zero known vulnerabilities at the time of the check.

## Continuing the phases

Extend the native layer only after it passes the same browser and place round trips. For external assets, first verify official owner-side upload and downloadable dependency identifiers on a private test model. For editable terrain, add a supported Roblox voxel output and test road protection against real engine terrain. For gameplay previews and weather, define what belongs in the browser simulator and validate the actual Roblox behaviour in the private experience. For private deployment of edits, follow the manual confirmation and compare the rendered Roblox place on the target phone.
