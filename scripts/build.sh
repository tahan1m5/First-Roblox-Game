#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source scripts/env.sh

if [[ $# -ne 0 ]]; then
  printf 'The native Market Square build takes no asset bindings.\n' >&2
  exit 2
fi

mkdir -p build
staging="$(mktemp -d build/.stage.XXXXXXXX)"
trap 'rm -rf -- "$staging"' EXIT
rojo_place="$staging/rojo-place.rbxl"
place="$staging/First-Roblox-Game.rbxl"

printf '\nValidate Rojo project and source mapping\n'
rojo sourcemap default.project.json --include-non-scripts --output "$staging/sourcemap.json"
test -s "$staging/sourcemap.json"

printf '\nBuild and inspect Roblox place\n'
rojo build default.project.json --output "$rojo_place"
printf '\nPackage static island geometry\n'
lune run scripts/bake-island.luau "$rojo_place" "$place"
test -s "$place"
lune run tests/place.luau "$place"

lune run tests/market-place.luau "$place"

mv -- "$place" build/First-Roblox-Game.rbxl
printf 'Built build/First-Roblox-Game.rbxl (%s bytes)\n' "$(wc -c < build/First-Roblox-Game.rbxl)"
