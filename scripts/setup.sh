#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

for prerequisite in git curl python3; do
  if ! command -v "$prerequisite" >/dev/null; then
    printf 'Missing required tool: %s\n' "$prerequisite" >&2
    exit 1
  fi
done

if [[ "$(uname -s):$(uname -m)" != 'Linux:x86_64' ]]; then
  printf 'Use an x86-64 Linux Codex Cloud machine or GitHub-hosted Ubuntu runner.\n' >&2
  exit 1
fi
if ! python3 -c 'import tomllib' 2>/dev/null; then
  printf 'Python 3.11 or newer is required.\n' >&2
  exit 1
fi

source scripts/env.sh
python3 scripts/install-tools.py

printf '\nInstalled tools\n'
rokit --version
rojo --version
lune --version
selene --version
stylua --version
git --version
