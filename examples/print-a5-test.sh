#!/usr/bin/env bash
set -euo pipefail
QUEUE="${QUEUE:-LJ2268}"
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
lp -d "$QUEUE" -t "A5 TEST PAGE" -o media=A5 "$DIR/a5-test.pdf"
