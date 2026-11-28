#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source scripts/env.sh

printf '\nStyLua formatting\n'
stylua --check src tests scripts

printf '\nSelene static analysis\n'
selene validate-config
selene validate-config --stdin < tests/selene.toml
selene src
selene --config tests/selene.toml tests scripts

printf '\nStandalone Luau type check and execution\n'
luau-analyze tests/smoke.luau tests/island-layout.luau
luau tests/smoke.luau
lune run tests/smoke.luau
luau tests/island-layout.luau
lune run tests/island-terrain.luau

printf '\nStaged art library and offline Roblox model inspection\n'
python3 scripts/check-art.py
python3 -m unittest discover -s tests -p test_art_intake.py

printf '\nMarket import and isolated showcase build\n'
python3 -m unittest discover -s tests -p test_market_import.py
bash tests/market-build.sh
