#!/usr/bin/env bash
set -euo pipefail
cmd="${1:?usage: run-if-cmd.sh <command> [args...]}"
shift || true
command -v "$cmd" >/dev/null 2>&1 || exit 0
exec "$cmd" "$@"
