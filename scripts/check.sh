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
