#!/usr/bin/env bash
# Lenovo LJ2268 Linux installer (CUPS + LHPL)
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
QUEUE="${QUEUE:-LJ2268}"
VARIANT="${VARIANT:-standard}"
DEVICE_URI="${DEVICE_URI:-}"
UPSTREAM_DIR="${UPSTREAM_DIR:-}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/ankitsingh99/ricoh-universal-ddst-driver.git}"
UPSTREAM_COMMIT="${UPSTREAM_COMMIT:-9cb929eabb2f5085c83b2b88e5eee6a479b70b1d}"
FILTER_DIR="${FILTER_DIR:-/usr/lib/cups/filter}"
KEEP_BUILD="${KEEP_BUILD:-0}"
CC="${CC:-gcc}"
CFLAGS="${CFLAGS:--O2 -Wall -Wextra}"

die() { echo "ERROR: $*" >&2; exit 1; }
usage() {
    cat <<USAGE
Usage: sudo ./install.sh [options]

Options:
  --queue NAME        CUPS queue name (default: LJ2268)
  --device URI        USB device URI (default: auto-detect usb://Lenovo/LJ2268)
  --variant NAME      standard|foomatic (default: standard)
                      standard = upstream-style direct CUPS raster filter
                      foomatic = foomatic-rip + Ghostscript wrapper (tested variant)
  --upstream-dir DIR  Use an existing checkout of ricoh-universal-ddst-driver
  --keep-build        Keep the temporary build directory
  -h, --help          Show this help

This script must be run as root (e.g. sudo ./install.sh).
It fetches the upstream driver source, builds only the LHPL filter, installs it
into FILTER_DIR, creates/updates the CUPS queue, and sets it as default.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --queue) [ $# -ge 2 ] || die "--queue needs a value"; QUEUE="$2"; shift 2 ;;
        --device) [ $# -ge 2 ] || die "--device needs a value"; DEVICE_URI="$2"; shift 2 ;;
        --variant) [ $# -ge 2 ] || die "--variant needs a value"; VARIANT="$2"; shift 2 ;;
        --upstream-dir) [ $# -ge 2 ] || die "--upstream-dir needs a value"; UPSTREAM_DIR="$2"; shift 2 ;;
        --keep-build) KEEP_BUILD=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown argument: $1 (use --help)" ;;
    esac
done

case "$VARIANT" in
    standard|foomatic) ;;
    *) die "--variant must be 'standard' or 'foomatic'" ;;
esac

[ "$(id -u)" -eq 0 ] || die "This installer must be run as root (sudo). See docs/no-root-install.md for a rootless fallback."

for cmd in gcc git patch lpadmin lpinfo lpstat; do
    command -v "$cmd" >/dev/null 2>&1 || die "Required command not found: $cmd"
done
command -v gs >/dev/null 2>&1 || die "Ghostscript not found. Install ghostscript and cups-filters."
if [ "$VARIANT" = "foomatic" ]; then
    { command -v foomatic-rip >/dev/null 2>&1 || [ -x /usr/lib/cups/filter/foomatic-rip ]; } || \
        die "foomatic-rip not found. Install cups-filters."
fi

printf '#include <cups/cups.h>\n#include <cups/raster.h>\n' | "$CC" -E - >/dev/null 2>&1 || \
    die "CUPS development headers missing. On Debian/Ubuntu: sudo apt install build-essential libcups2-dev libcupsimage2-dev"
printf '#include <cups/raster.h>\n' | "$CC" -E - >/dev/null 2>&1 || \
    die "CUPS image/raster headers missing. On Debian/Ubuntu: sudo apt install libcupsimage2-dev"

BUILD="$(mktemp -d "${TMPDIR:-/tmp}/lj2268-build.XXXXXX")"
cleanup() {
    if [ "$KEEP_BUILD" -eq 0 ]; then
        rm -rf "$BUILD"
    else
        echo "Build directory kept at: $BUILD"
    fi
}
trap cleanup EXIT

if [ -n "$UPSTREAM_DIR" ]; then
    SRC="$UPSTREAM_DIR"
    [ -f "$SRC/rastertoricohlhpl.c" ] || die "Not a ricoh-universal-ddst-driver checkout: $SRC"
else
    SRC="$BUILD/ricoh-universal-ddst-driver"
    echo "Cloning upstream driver source ..."
    git clone "$UPSTREAM_URL" "$SRC" >/dev/null 2>&1 || die "git clone failed (network or URL problem)"
    git -C "$SRC" checkout --detach "$UPSTREAM_COMMIT" >/dev/null 2>&1 || \
        die "Pinned upstream commit not found: $UPSTREAM_COMMIT"
fi

PATCH_FILE="$SCRIPT_DIR/patches/upstream-lhpl-a5.patch"
if [ -f "$PATCH_FILE" ] && ! grep -q "LHPL_REF_WIDTH_01MM" "$SRC/rastertoricohlhpl.c"; then
    echo "Applying A5 page-size patch ..."
    ( cd "$SRC" && patch -p1 --batch --forward < "$PATCH_FILE" ) || die "Failed to apply A5 patch"
fi

echo "Building LHPL filter ..."
CUPS_CFLAGS=""
CUPS_LIBS="-lcups"
if command -v cups-config >/dev/null 2>&1; then
    CUPS_CFLAGS="$(cups-config --cflags 2>/dev/null || true)"
    CUPS_LIBS="$(cups-config --libs 2>/dev/null || echo -lcups)"
fi
# shellcheck disable=SC2086
"$CC" $CFLAGS -I"$SRC/jbig" $CUPS_CFLAGS -o "$BUILD/rastertoricohlhpl" \
    "$SRC/rastertoricohlhpl.c" "$SRC/jbig/jbig85.c" "$SRC/jbig/jbig_ar.c" $CUPS_LIBS

echo "Installing filter to $FILTER_DIR ..."
install -d -m 0755 "$FILTER_DIR"
install -m 0755 "$BUILD/rastertoricohlhpl" "$FILTER_DIR/rastertoricohlhpl"

case "$VARIANT" in
    standard) PPD_SRC="$SCRIPT_DIR/ppd/lenovo-lj2268-lhpl.ppd" ;;
    foomatic) PPD_SRC="$SCRIPT_DIR/ppd/lenovo-lj2268-lhpl-foomatic.ppd" ;;
esac

PPD_TMP="$BUILD/lj2268.ppd"
if [ "$VARIANT" = "foomatic" ] && [ "$FILTER_DIR" != "/usr/lib/cups/filter" ]; then
    sed "s#/usr/lib/cups/filter/rastertoricohlhpl#${FILTER_DIR}/rastertoricohlhpl#g" "$PPD_SRC" > "$PPD_TMP"
else
    cp "$PPD_SRC" "$PPD_TMP"
fi
# foomatic-rip reads PPD lines with a 256-byte buffer; keep the command line short.
awk 'length($0) > 255 { found=1; print "PPD line too long: " length($0) > "/dev/stderr" } END { exit found }' "$PPD_TMP" || \
    die "Generated PPD has a line longer than 255 bytes. Use a shorter FILTER_DIR."

if [ -z "$DEVICE_URI" ]; then
    DEVICE_URI="$(lpinfo -v 2>/dev/null | awk '/^direct usb:\/\/Lenovo\/LJ2268/ {print $2; exit}')"
fi
if [ -z "$DEVICE_URI" ]; then
    die "Could not auto-detect usb://Lenovo/LJ2268. Connect the printer and re-run, or pass --device 'usb://Lenovo/LJ2268?serial=...'"
fi

echo "Configuring CUPS queue '$QUEUE' -> $DEVICE_URI ..."
lpadmin -p "$QUEUE" -E -v "$DEVICE_URI" -P "$PPD_TMP" -D "Lenovo LJ2268 (LHPL)" -L "USB"
cupsenable "$QUEUE" 2>/dev/null || true
cupsaccept "$QUEUE" 2>/dev/null || true
lpadmin -d "$QUEUE"

if [ -d /usr/share/cups/model ]; then
    install -m 0644 "$PPD_TMP" /usr/share/cups/model/lenovo-lj2268-lhpl.ppd
fi

echo
echo "Installed. Queue: $QUEUE (variant: $VARIANT)"
lpstat -p "$QUEUE" 2>/dev/null || true
echo "Test page: lp -d $QUEUE -o media=A4 $SCRIPT_DIR/examples/hello-world.pdf"
