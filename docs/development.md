# Cloud development guide

## Initial setup

1. In Codex Cloud environment settings, select `tahan1m5/First-Roblox-Game` and the branch containing this scaffold. Use an x86-64 Linux machine with Bash, Git, curl, CA certificates, and Python 3.11 or newer. The managed machine already supplies them.
2. Under restricted Internet access, allow HTTPS to `github.com` and `release-assets.githubusercontent.com`. The package managers preset includes both. The managed GitHub integration handles Git checkout. Setup uses public release archives and requires no credentials, secrets, runtime services, or manually configured environment variables.
3. Use `bash scripts/setup.sh` as the setup command with the checkout as the working directory. If Codex starts the script from `/workspace`, use `cd /workspace/First-Roblox-Game && bash scripts/setup.sh`.
4. Run `bash scripts/check.sh` and `bash scripts/build.sh` in the checkout. Once the environment can access the scaffold on GitHub, review the setup in environment settings and publish the environment for future Codex tasks.

## Tools and pins

| Tool | Pin | Role |
| --- | --- | --- |
| Rokit | 1.2.0 | Resolves pinned tools from the project manifest |
| Luau CLI | 0.740 | Runs portable Luau and type-checks the standalone test |
| Rojo | 7.7.1 | Validates the project, builds a place, and optionally syncs with Studio |
| Lune | 0.11.1 | Executes standalone tests and reads Rojo's binary place |
| Selene | 0.32.0 | Checks Lua and Luau for suspicious code and unknown globals |
| StyLua | 2.6.0 | Formats Luau consistently |
| Git | Supplied by Cloud and the Ubuntu runner | Records and shares changes |

The Lune release embeds Luau 0.740, so the standalone CLI uses the same language version. Roblox Studio updates independently. Check the official release notes before using a new language feature. [Lune dependency lockfile](https://github.com/lune-org/lune/blob/v0.11.1/Cargo.lock) · [Luau 0.740](https://github.com/luau-lang/luau/releases/tag/0.740)

`rokit.toml` pins the tools Rokit manages. `scripts/releases.toml` pins the Linux archives and their publisher SHA-256 digests. Setup downloads with HTTPS, verifies the archives, then populates a project-local Rokit 1.2.0 cache and runs `rokit install` to create the tool launchers. That avoids requiring the GitHub API. The upstream Luau archive uses its own version scheme and is installed alongside Rokit. Update a tool's pin, archive, and digest together and rerun setup, checks, and build. Verify the updates against each project's official releases. [Rokit](https://github.com/rojo-rbx/rokit/tree/v1.2.0) · [Rojo](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1) · [Selene](https://github.com/Kampfkarren/selene/releases/tag/0.32.0) · [StyLua](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0)

Run `source scripts/env.sh` when you want direct access to tools in a Bash terminal. It sets project-local `ROKIT_ROOT` and `XDG_CACHE_HOME`, and prepends the project tool directories to `PATH`. The scripts activate tools for themselves. Setup is safe to run again and reuses verified downloads. The GitHub Actions runner uses Ubuntu 24.04 and pins its actions to commit SHAs.

### Refreshing the Roblox lint definitions

Selene reads the checked-in `roblox.yml`. It was generated with Selene 0.32.0 from Roblox Client Tracker commit `4f0309a13265353b6f60979162b44160c7cff303`. The source dump has SHA-256 `b688b9894bfa81429cd48005ae300218e4d44cbe7f78eae1980ac0643c500d7c`. Pinning the definitions keeps lint output consistent and lets the released Selene binary lint behind the Cloud proxy. [Selene generator](https://github.com/Kampfkarren/selene/blob/77986ebb6bd5ef9406b5dc5b6fb13cb972550833/selene/src/roblox/generate_std.rs) · [Pinned API dump](https://github.com/CloneTrooper1019/Roblox-Client-Tracker/blob/4f0309a13265353b6f60979162b44160c7cff303/API-Dump.json)

Refresh this file when you need new Roblox API definitions. Choose and record the new API dump commit and digest. In a temporary copy of the pinned Selene source, put the verified dump beside `generate_std.rs` as `API-Dump.json`. Point `API_DUMP` to `include_str!("API-Dump.json")` and replace the network read with `serde_json::from_str(API_DUMP)`, preserving the parse error context. With Rust and Cargo available in that temporary environment, run `cargo build --locked -p selene` and then run the compiled binary with `generate-roblox-std` from a separate output directory. Copy in the generated `roblox.yml`, retain its provenance comment and remove the generator timestamp comment and `last_updated` field. Run the normal checks. Rust and access to the API dump are only needed for this maintainer operation.

## Make a change in the cloud

For the first upload from the empty repository, review `git status`, stage the Phase 1 files, commit them, name the first branch `main`, then push that branch through your authorized GitHub workflow. Normally, start from the existing branch, use `git switch -c your-change`, then:

1. Edit and review the source and documentation. Use `git status` and `git diff` to see your changes.
2. Run `source scripts/env.sh` and `stylua src tests` to format edited files.
3. Run `bash scripts/check.sh` for the formatting, lint, type and unit tests. Run `bash scripts/build.sh` for the Rojo validation and place build.
4. Stage intended files with `git add <files>`. Commit with `git commit -m "Describe the change"`, push the branch, and open a pull request in GitHub.
5. Review the automated checks before merging. Keep build artifacts, tool caches, credentials, and private player data out of Git.

The standalone Luau and Lune tests exercise portable code. Lune also decodes the built place and checks the Roblox service and folder layout. Roblox physics, rendering, real player replication, device performance, and platform services require a Studio or Roblox runtime test.

## Download and open a build

Once the workflow is on GitHub, open the repository's **Actions** tab, select **Validate and build Roblox place**, and open a successful run. Under **Artifacts**, download **first-roblox-game-place**, extract the zip, and open **First-Roblox-Game.rbxl** from Roblox Studio. Sign in to GitHub with access to the repository. The workflow retains artifacts for seven days. Run it again from **Run workflow** on a branch with the workflow if the artifact expired. The workflow validates builds and uploads artifacts to GitHub. Publishing an experience to Roblox is a separate, manual operation. [GitHub artifact downloads](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)

For a cloud-built place before CI runs, download `build/First-Roblox-Game.rbxl` from the Codex workspace if your client provides file download. Roblox Studio is needed on a supported Windows or macOS machine only for engine work. Use a supported machine that can run Studio comfortably if your laptop struggles. [Roblox Studio requirements](https://create.roblox.com/docs/studio/setup)

### Optional Rojo synchronization

The place-file workflow needs only Studio on the desktop. For live sync on a supported Studio machine, install the matching Rojo 7.7.1 desktop CLI and Studio plugin, put a copy of the checkout on that machine, and run `rojo serve default.project.json --address 127.0.0.1` from the checkout. In a test place, open the Studio **Plugins** tab, open Rojo, and connect to the local server. Keep the server bound to loopback. A Studio plugin on your laptop cannot reach Codex Cloud's loopback address. Use the built place when the checkout and Studio are on different machines. [Rojo installation and sync](https://rojo.space/docs/v7/getting-started/installation/)

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| No files in the checkout | Verify that the scaffold has been committed and pushed to the GitHub branch selected in cloud settings. |
| `command not found` | Run setup, then source `scripts/env.sh` from the checkout for direct commands. |
| Download failed | Check the GitHub release hosts in restricted network settings. Check the printed URL and rerun setup after access is restored. |
| SHA-256 mismatch | Check the official release and recorded digest. If a publisher changed an asset, review it before updating the verified pin. |
| Syntax, format, or lint failure | Read the first file and line in the output, fix it, then rerun checks. |
| Rojo cannot find a folder | Check `default.project.json`, filename case, and the empty-folder placeholders. |
| Workflow passed but the artifact is missing | Check access, retention time, and that you opened the correct successful run. |
| Studio sync fails | Use a matching plugin and CLI from the same release. Ensure Studio and the server are on the same machine and read the Rojo console output. |

Review GitHub Actions usage for your account before enabling recurring private-repository builds. This project assumes the included runner allowance and provisions no paid services.
