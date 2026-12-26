#!/usr/bin/env bash
set -euo pipefail
file="${1:?usage: run-if-exists.sh <file> [args...]}"
shift || true
[ -x "$file" ] || exit 0
"$file" "$@"
