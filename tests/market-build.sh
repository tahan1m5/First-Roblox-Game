#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source scripts/env.sh
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
python3 tests/test_market_import.py "$stage/fixture.json"
rojo build default.project.json --output "$stage/base.rbxl"
lune run scripts/bake-island.luau "$stage/base.rbxl" "$stage/court.rbxl" "$stage/fixture.json"
lune run tests/market-place.luau "$stage/court.rbxl" "$stage/fixture.json"
