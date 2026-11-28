# Native Market Square playtest

The Commoner Village square now builds entirely from Roblox-native Parts and materials. No GLB import, image upload, bindings file, or preparation run is needed. The existing village spawn is at **X −48, Z 800**. Walk east about **95 studs** to the fountain at **X 47, Z 816**. A gabled limestone arch marks the approach. The court includes fan-pattern cobblestone setts, a tiered fountain, two carved benches, two brass lanterns, rose planters, and branching green and burgundy trees. The continuous floor remains collidable; most decoration has collision disabled. The court streams as one atomic model and has a checked budget of 480 native Parts and two short-range unshadowed lights.

## Build and review

1. In Codex Cloud, run `bash scripts/check.sh` and `bash scripts/build.sh`. The place appears at `build/First-Roblox-Game.rbxl`.
2. The **Validate and build Roblox place** GitHub Action runs automatically on a push to `main` and publishes a downloadable build artifact. Validation does not publish to Roblox.
3. When you authorize a private playtest, open the repository’s [Actions page](https://github.com/tahan1m5/First-Roblox-Game/actions), tap **Deploy to private Roblox test → Run workflow**, choose **main**, tick **I confirmed this is the private test experience**, then tap **Run workflow**. No preparation run ID is required. The workflow checks the audience and device settings before publishing. [Private deployment guide](../private-mobile-playtesting.md)
4. On your phone, close any previous Roblox session and reopen the private experience using the **Open on Roblox** link in the successful deployment run. Inspect the arch and fountain at avatar height, walk around the basin, check the stone paths and lantern light at low graphics, and watch for stutter or missing scenery. Only an actual mobile session can confirm appearance and performance.

The previously uploaded Roblox assets and their `market-import-state` artifacts are retained for possible future work. The staged GLBs, image sources, catalog, import code, and checkpoint preservation workflow remain in the repository. The old importer is not run by GitHub Actions. They are not part of this place build. GitHub artifacts expire according to GitHub retention; download any checkpoint you need to keep long term. See [art library](README.md).
