# Darling Kingdom private deployment

The native Market Square is included in every ordinary build. The private deployment workflow builds directly from `main`; it needs no external asset import or preparation run. [Market Square review instructions](art/market-playtest.md)

For approved Browser World Editor changes, supply the committed `editor/submissions/*.changes.json` file from `main` in the optional workflow input. The workflow rebuilds and verifies it before publishing. Leave the field blank for a normal game build. [World Editor guide](../editor/README.md)


Use Codex Cloud to edit, check and build the game. GitHub Actions sends the validated build to Roblox. The Roblox client on each supported device runs the actual game. Your development laptop only needs a browser.

## 1. Get an existing private test experience

1. Sign in to Roblox in your browser. In **Creator Dashboard → Creations → Experiences**, select your personal account in the creator switcher. Look for an unused experience you own and are willing to overwrite. A dedicated test experience keeps the first upload away from anything you want to preserve. [Creator Dashboard](https://create.roblox.com/dashboard/creations)
2. Open the experience and go to **Publish settings → Manage Audience → Manage access**. Keep it in **Playtest**, with access limited to yourself or people you explicitly invite. Leave **Public**, including **Friends** under Public, disabled. Click **Save Changes** if you changed anything. Start by using the same Roblox account on your phone. [Roblox audience settings](https://create.roblox.com/docs/production/publishing/publish-games-and-places#target-audience)
3. In the experience sidebar, open **Configurations → Places** and click the start place. In an address like `https://create.roblox.com/dashboard/creations/experiences/123/places/456/configure`, `123` is your **Universe ID** and `456` is your **Place ID**. Save both numbers for step 3. Roblox's deployment workflow checks that the place is the start place and phone support is enabled.

If you have no suitable experience, the documented Open Cloud API updates an existing place. Roblox's official creation guide uses Studio for the first publish. The supported fallback is a one-time session on a borrowed or otherwise available Windows or macOS computer that already has Studio. Sign in as yourself, choose a template under **Open a Template**, click **File → Publish**, name it `Darling Kingdom - Private Test`, and click **Save**. Leave the audience on **Playtest** and sign out on that computer when finished. Then return to step 1. You can skip this session if you already have a suitable private experience. A completely Studio-free first creation from an account with no existing place is unverified. [Roblox creation guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places) · [Open Cloud publishing guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)

## 2. Create the Roblox publishing key

1. Open **Creator Dashboard → API Keys → Create API Key** under your personal account. Name the key `GitHub private test publisher`. [API Keys page](https://create.roblox.com/dashboard/credentials?activeTab=ApiKeysTab)
2. Under **Access Permissions → Select API System**, select **universe**. Keep **Restrict by Experience** enabled, select only the dedicated private test experience, and choose **publish**. The workflow uses the read-only **Get Universe** endpoint for the safety checks and the official place publishing endpoint to upload. Leave other scopes off.
3. Set an expiration date. Standard GitHub-hosted runners have changing outgoing IPs, so leave **Restrict IP addresses** off for this workflow. The key remains restricted to the one experience. Click **Save & Generate key** and paste the key directly into the GitHub secret in step 3. Keep the key out of chat, files, screenshots, and workflow inputs. [Roblox API key settings](https://create.roblox.com/docs/cloud/auth/api-keys) · [GitHub hosted-runner IP addresses](https://docs.github.com/en/actions/reference/runners/github-hosted-runners#ip-addresses)

## 3. Configure the GitHub environment

1. Open the repository in GitHub. Click **Settings → Environments → New environment**. Enter `roblox-private-test` and click **Configure environment**. If it already exists, click its name. [Repository environment settings](https://github.com/tahan1m5/First-Roblox-Game/settings/environments)
2. Under **Deployment branches and tags**, choose **Selected branches and tags**. Click **Add deployment branch or tag rule**, choose **Branch**, enter `main`, and click **Add rule**. This protects the environment independently of the workflow's branch check.
3. Under **Environment secrets**, click **Add environment secret**. Set **Name** to `ROBLOX_OPEN_CLOUD_API_KEY`, paste the key into **Value**, and click **Add secret**.
4. Under **Environment variables**, click **Add environment variable** twice. Add `ROBLOX_UNIVERSE_ID` with the numeric Universe ID and `ROBLOX_PLACE_ID` with the numeric start-place ID. Click **Add variable** for each. The IDs are configuration values. The API key belongs in **Environment secrets**. [GitHub environment instructions](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)

## 4. Deploy and play

Before an authorized deployment, confirm the GitHub environment targets the approved Darling Kingdom test experience. Publishing replaces the content of the configured start place.

1. Open the repository's **Actions** tab. Select **Deploy to private Roblox test → Run workflow**, select **main**, then check **I confirmed this is the private test experience** and click the green **Run workflow** button. [Deployment workflow](https://github.com/tahan1m5/First-Roblox-Game/actions/workflows/deploy-private.yml)
2. Open the new run. The workflow installs the pinned tools, runs checks, and builds and inspects the place. It verifies private visibility, the configured start place, and phone support before upload. A successful run reports the published revision and has an **Open on Roblox** link in the **Summary**. The workflow only changes the place content. Keep access settings on Playtest while a deployment runs.
3. On your phone, sign in with the Roblox owner account. Open the **Open on Roblox** link, or type `https://www.roblox.com/games/YOUR_PLACE_ID` into your phone browser using the start-place ID. Tap **Play** and open the Roblox app when prompted. Close any already running test session before joining the new build. Use the same join link in the Roblox tablet and PC clients when those devices are enabled for the private experience. [Device test checklist](TESTING.md#device-tests-for-a-future-private-build)
4. If you invite someone later, use the **Playtest** audience controls or grant **Play** access for their Roblox account. Ask them to sign in with the invited account. Leave public access disabled.

## Troubleshooting

| Symptom | What to do |
| --- | --- |
| Deployment job skipped | Run it from `main` and check the private-test confirmation. |
| Missing key or IDs | Open **Settings → Environments → roblox-private-test** and check the exact names above. |
| Roblox returns 401 or 403 | Check that the key is enabled, unexpired, scoped to this experience with **publish**, and usable from a GitHub-hosted runner. Generate a replacement key if needed and update the GitHub secret. |
| Roblox returns 404 or rejects the start place | Check both IDs using **Configurations → Places** in Creator Dashboard. |
| Visibility or phone-support check fails | Verify the experience under **Publish settings → Manage Audience**. In its configuration, check **Playable Devices** or **Supported Devices** if that control is available and enable **Phone**. If you cannot edit this setting in the dashboard, use a private test experience that already supports phones. |
| Upload was accepted but the run timed out or lost the connection | Look under **Configurations → Places → your start place → Version History** before running the workflow again. An accepted upload can finish after the runner stops waiting. |
| Phone cannot join | Check that the account in the app is the owner or has play access, that the link uses the place ID, and that a published version exists. Roblox account and device eligibility still apply. |

## Cloud-only limits and device standards

- Codex Cloud and GitHub Actions can build and test portable code. Roblox clients are needed to verify rendering, input, loading, memory, and live networking. Studio-only editing, debugging, profiling views, and device simulation remain separate.
- Roblox lists instance types with Studio-only publishing changes, including `EditableImage`, `EditableMesh`, `PartOperation`, `SurfaceAppearance`, and `BaseWrap`. Check official limits when choosing future assets and keep the private build compatible with the cloud workflow. [Open Cloud publishing limits](https://create.roblox.com/docs/cloud/guides/usage-place-publishing#limitations)
- Prefer Roblox-native materials and small, reusable assets. Design for touch and smaller screens, cap expensive effects, and check real load times, responsiveness, frame rate, and memory on a low-end phone when adding gameplay. Keep such checks in each future feature's acceptance criteria. [Roblox cross-platform guide](https://create.roblox.com/docs/projects/cross-platform) · [Technical standards](architecture.md)
- The Roblox API call runs on the GitHub runner. The ordinary Codex setup needs only the existing GitHub release hosts. No Roblox credentials or connection are needed in Codex.
