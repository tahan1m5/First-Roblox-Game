#!/usr/bin/env bash
# Source from Bash to activate tools in the current shell.
project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export ROKIT_ROOT="$project_root/.toolchain/rokit"
export XDG_CACHE_HOME="$project_root/.toolchain/cache"
case ":$PATH:" in
  *":$ROKIT_ROOT/bin:"*) ;;
  *) export PATH="$ROKIT_ROOT/bin:$project_root/.toolchain/bin:$PATH" ;;
esac
unset project_root
