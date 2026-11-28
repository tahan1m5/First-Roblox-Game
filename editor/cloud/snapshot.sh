#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
source scripts/env.sh
bash scripts/build.sh
lune run editor/cloud/bridge.luau snapshot build/First-Roblox-Game.rbxl build/Darling-Kingdom.snapshot.json
printf 'Private snapshot: build/Darling-Kingdom.snapshot.json\n'
