#!/usr/bin/env bash
set -euo pipefail
QUEUE="${QUEUE:-LJ2268}"
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
lp -d "$QUEUE" -t "Hello World" -o media=A4 "$DIR/hello-world.pdf"
