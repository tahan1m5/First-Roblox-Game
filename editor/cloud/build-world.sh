#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
source scripts/env.sh
changes="${1:?Pass the exported darling changes JSON file}"
destination="build/editor-review"
mkdir -p "$destination"
staging="$(mktemp -d build/.editor.XXXXXXXX)"
trap 'rm -rf -- "$staging"' EXIT

bash editor/cloud/snapshot.sh
node editor/cloud/validate.ts build/Darling-Kingdom.snapshot.json "$changes" "$staging/changes.json"
lune run editor/cloud/bridge.luau apply build/First-Roblox-Game.rbxl "$staging/Darling-Kingdom.review.rbxl" "$staging/changes.json" "$staging/BrowserEditorObjects.rbxmx"
cat > "$staging/objects.project.json" <<'JSON'
{"name":"Browser Editor Objects","tree":{"$className":"DataModel","Workspace":{"$className":"Workspace","BrowserEditorObjects":{"$path":"BrowserEditorObjects.rbxmx"}}}}
JSON
rojo build "$staging/objects.project.json" --output "$staging/roundtrip.rbxl"
lune run editor/cloud/verify.luau build/First-Roblox-Game.rbxl "$staging/Darling-Kingdom.review.rbxl" "$staging/roundtrip.rbxl" "$staging/changes.json"
mv "$staging/Darling-Kingdom.review.rbxl" "$staging/BrowserEditorObjects.rbxmx" "$staging/objects.project.json" "$staging/changes.json" "$destination/"
printf 'Validated review place and Rojo objects: %s\n' "$destination"
