# Darling Kingdom World Editor

Open the actual Darling Kingdom island and edit the native Market Square scenery in a browser. The editor runs separately from the game and uses Three.js for the viewport. Roblox tools run in Codex Cloud or GitHub Actions.

## Start editing

1. Download and extract `Darling-World-Editor.zip` from the [Package Darling World Editor workflow](https://github.com/tahan1m5/First-Roblox-Game/actions/workflows/editor-download.yml). The extracted folder contains `Darling-World-Editor.html` and `Darling-Kingdom.snapshot.json`. Double click the HTML file to open it in Chrome or Edge. You can also open that pair of files from a Codex build.
2. Click **Open**, then select the snapshot JSON. **Market** frames the fountain and **Island** shows the whole map.
3. Click a part or search for it in **Explorer**. Hold **Shift** to select several. Drag to orbit and right drag to pan. Scroll to zoom. Double click an Explorer row or press **F** to frame it.
4. Choose **Move**, **Rotate**, or **Scale**, then drag a gizmo handle. You can enter values in **Properties** and change the material, colour, transparency, and collision. **Snap** uses 1 stud translation, 15° rotation, and quarter step scale snapping.
5. Add objects from **Parts** and **Kits**. Drag a kit into the scene to place it on a surface. In **Land**, select a planting brush and click open terrain. The brush places native parts.
6. Right click for grouping, align and distribute, snap to cursor, lock, hide, and duplicate. Grouping and reparenting apply to new objects. Lock and hide are working view controls for the current session. Set **Transparency** for a saved appearance change.
7. In **Lighting**, choose a preset or adjust its properties. The viewport approximates Roblox lighting. Roblox renders the serialized effects.
8. Click **Play preview** to walk with WASD or the arrows, jump with Space, and drag to look. **Change camera** switches between first and third person. **Exit preview** returns to editing.

The island, roads, paths, spawn and district geometry are visible references. The existing editable parts are in `MarketArtCourt`. This protects navigation while you work on the square.

## Save and compare

- **Save** downloads a portable `.project.json` containing your snapshot and edits. **Open** can reopen this file directly. It also stores a version in the current browser.
- The editor autosaves your current project in this browser. **Help → Saved versions** opens the last 12 manual versions for the current baseline. Private browsing or browser cleanup can remove this storage. Keep the downloaded file for a backup.
- **Help → Compare with base** lists changed objects and properties, deletions, additions, and lighting. Use **Undo** and **Redo** with Ctrl+Z and Ctrl+Shift+Z.
- **Export changes** downloads a smaller `.changes.json` for cloud validation. It contains the edits and a baseline ID. To reopen it, open the matching snapshot first. A snapshot from a changed scene may require you to make the edits again.

## Import assets

Choose **Toolbox → Assets → Import RBXMX**, then select a native Roblox XML model. You can also drag it into the viewport or paste a direct HTTPS `.rbxmx` address in **Import via HTTPS**. The host must allow cross-origin downloads. If access fails, download the file first and use the picker. The library can reinsert and favourite models in the current session.

The importer accepts Models, Folders, Parts and native wedge variants. It reads CFrames, shapes, size, native material, colour and collision. It limits the model to 2 MB, 600 objects and 24 levels. Use only files you own or have permission to reuse. Keep a copy of the asset licence with your project records. Check the model in the viewport, save the project, then run cloud validation. The cloud tests exercise a native model from browser import through a Rojo rebuild.

Textured MeshParts, external model formats, images and audio require reviewed Roblox uploads and verified asset ownership or experience access. That upload path is outside this editor. The Assets API can create a Model from a GLB, and the Model ID alone does not identify its internal geometry assets. The example pipeline in the repository remains preserved for future work. See the [Roblox Assets API](https://create.roblox.com/docs/cloud/guides/usage-assets).

## Validate and review a build

1. Export your `.changes.json` and attach it to the Codex task. Ask for a review build. Codex can run `bash editor/cloud/build-world.sh <path-to-changes.json>` and return the file.
2. To use GitHub, commit only your changes JSON to `editor/submissions/` on an approved review branch, with a name ending in `.changes.json`. This repository is public. Confirm the edits can be made public before uploading the changes file. The editor branch publishes its baseline snapshot for the laptop test. Keep your project backups and review place files private.
3. After the editor workflow exists on the default branch, open **Actions → Browser world editor checks → Run workflow**. Select your review branch, enter the relative changes file path, and click **Run workflow**. Open the run and read **Validate an explicitly submitted changes file**. The validation workflow checks your submission in place.
4. The cloud command produces `build/editor-review/Darling-Kingdom.review.rbxl` for Roblox review, plus `BrowserEditorObjects.rbxmx` and `objects.project.json` for the new objects. The change file carries edits to generated scenery and lighting. The base game build remains available separately.
5. After approving the reviewed changes in a PR and merging the changes file to `main`, open **Actions → Deploy to private Roblox test → Run workflow**. Select **main**, tick the private-experience confirmation, and enter the reviewed file under **Optional approved editor/submissions/*.changes.json file on main**. The workflow rebuilds that exact file against the current baseline, checks the private experience, and publishes the validated build. Leave the field empty to build the game without an editor submission. [Private deployment guide](https://github.com/tahan1m5/First-Roblox-Game/blob/feature/browser-world-editor/docs/private-mobile-playtesting.md)

## Free hosting

The standalone HTML file is the direct way to use the editor without a hosted account. GitHub Pages is also available for a public GitHub repository on GitHub Free. After merging this feature and reviewing the public bundle, use **Settings → Pages → Build and deployment → Source → GitHub Actions**. Then go to **Actions → Host browser world editor on GitHub Pages → Run workflow**, select **main**, and run it. On success open the URL in the workflow deployment card. The only deployed folder is `editor/dist`, which contains the editor code, stylesheet, and HTML. Open your snapshot from disk in the hosted app. GitHub Pages has no access to the snapshot or project file. [GitHub Pages availability](https://docs.github.com/en/pages/getting-started-with-github-pages/about-github-pages)

## Develop and verify in Codex Cloud

```bash
bash scripts/setup.sh
npm ci --prefix editor
npm --prefix editor test
npm --prefix editor run build
bash editor/cloud/snapshot.sh
node editor/cloud/standalone.mjs
EDITOR_CHROMIUM=/usr/bin/chromium npm --prefix editor run test:browser
bash editor/cloud/build-world.sh build/editor-test/browser.changes.json
```

Use an installed Chromium binary or install the Playwright Chromium version in the cloud. The browser test uses the production bundle and creates screenshots and a performance sample in `build/editor-test/`. For development, run `npm --prefix editor run dev` in the cloud. See [format and security notes](COMPATIBILITY.md).
