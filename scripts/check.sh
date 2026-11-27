#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source scripts/env.sh

printf '\nStyLua formatting\n'
stylua --check src tests

printf '\nSelene static analysis\n'
selene validate-config
selene validate-config --stdin < tests/selene.toml
selene src
selene --config tests/selene.toml tests
# Also exercise Roblox globals while the runtime source directories are empty.
printf 'local runService = game:GetService("RunService")\nassert(runService ~= nil, "RunService is required")\n' | selene -

printf '\nStandalone Luau type check and execution\n'
luau-analyze tests/smoke.luau
luau tests/smoke.luau
lune run tests/smoke.luau
