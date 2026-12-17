#!/usr/bin/env bash
# Remove the Lenovo LJ2268 LHPL CUPS setup.
set -euo pipefail

QUEUE="${QUEUE:-${1:-LJ2268}}"
FILTER_DIR="${FILTER_DIR:-/usr/lib/cups/filter}"

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run as root: sudo $0" >&2
    exit 1
fi

echo "Removing CUPS queue '$QUEUE' ..."
cancel -a "$QUEUE" 2>/dev/null || true
lpadmin -x "$QUEUE" 2>/dev/null || true
rm -f "$FILTER_DIR/rastertoricohlhpl"
rm -f /usr/share/cups/model/lenovo-lj2268-lhpl.ppd
echo "Removed queue and filter."
