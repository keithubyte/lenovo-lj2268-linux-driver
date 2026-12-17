# Lenovo LJ2268 Linux Driver (CUPS + LHPL)

Native Linux printing for the **Lenovo LJ2268** USB laser printer, using the
community **Ricoh LHPL** filter and Lenovo-specific CUPS PPD files.

## Why this project exists

The Lenovo LJ2268 reports `CMD:GDI` and speaks Lenovo's private **LHPL**
(Low-End Host-based Page Language), not PCL or PostScript. Common generic Linux
drivers such as brlaser emit `@PJL ENTER LANGUAGE=PCL`, which this printer
silently ignores: the job reaches the printer and "completes" in CUPS, but no
paper comes out.

Lenovo does not publish a Linux driver for this model. The community project
[ricoh-universal-ddst-driver](https://github.com/ankitsingh99/ricoh-universal-ddst-driver)
reverse-engineered the LHPL protocol and implemented the CUPS filter
(`rastertoricohlhpl`). This repository adds the missing Lenovo LJ2268 packaging:

- ready-to-use Lenovo LJ2268 PPDs,
- an installer that builds the upstream LHPL filter and creates a CUPS queue,
- tested Ubuntu/Linux instructions and troubleshooting notes,
- a sample page for verifying a fresh installation.

## Verified environment

- Ubuntu 26.04.1 LTS, CUPS 2.4.16, Ghostscript 10.06.0
- Lenovo LJ2268 over USB, USB ID `17ef:5439`
- A4 and A5 (148 x 210 mm), 600 dpi, single-sided (duplex is not supported by this printer)
- A5 test page and a real A4-designed worksheet printed successfully on A5 paper
- A4 output is byte-for-byte identical before and after the A5 patch
- Both the standard test page and a "Hello World" page printed successfully
- Upstream `rastertoricohlhpl` was built and tested on this machine

The upstream project's README also reports LJ2268 LHPL verification on macOS
Apple Silicon by [@glamic](https://github.com/glamic).

## Install

### Debian / Ubuntu

```bash
sudo apt update
sudo apt install -y build-essential git ghostscript cups cups-client cups-filters \
    libcups2-dev libcupsimage2-dev

git clone https://github.com/keithubyte/lenovo-lj2268-linux-driver.git
cd lenovo-lj2268-linux-driver
sudo ./install.sh
```

The installer:

1. clones [ricoh-universal-ddst-driver](https://github.com/ankitsingh99/ricoh-universal-ddst-driver)
   at the pinned commit `9cb929eabb2f5085c83b2b88e5eee6a479b70b1d`,
2. compiles only the LHPL filter (`rastertoricohlhpl`),
3. installs it into `/usr/lib/cups/filter/`,
4. installs a PPD and creates the queue `LJ2268`, pointing at the detected
   `usb://Lenovo/LJ2268` device,
5. sets `LJ2268` as the default queue.

If auto-detection fails, connect and power on the printer first, then pass the
URI explicitly:

```bash
lpinfo -v | grep -i lj2268
sudo ./install.sh --device 'usb://Lenovo/LJ2268?serial=VP00275213VP20052101'
```

Options:

```
--queue NAME        CUPS queue name (default: LJ2268)
--device URI        USB device URI
--variant NAME      standard | foomatic (default: standard)
--upstream-dir DIR  Use an existing checkout instead of cloning
--keep-build        Keep the temporary build directory
```

### Two PPD variants

- **standard** (default): the upstream-style PPD uses the direct CUPS raster
  filter: `application/vnd.cups-raster → rastertoricohlhpl`.
- **foomatic**: a PPD using CUPS's `foomatic-rip` plus Ghostscript, which is the
  exact chain verified on Ubuntu 26.04 while working around a no-root filter
  permission restriction. It supports A4 and A5 at 600 dpi.

If the default variant does not print on your system, try:

```bash
sudo ./install.sh --variant foomatic
```

## A5 support

A5 (148 x 210 mm) is supported and was physically verified. The installer
applies `patches/upstream-lhpl-a5.patch` to upstream `rastertoricohlhpl.c`:

- the physical page size in the `@sp` header is derived from the CUPS raster
  instead of being hardcoded to A4 (A5 becomes 1480 x 2100 in 0.1 mm units),
- narrower paper is fed centered on the A4-width path, so the raster is shifted
  horizontally by half the width difference (31 mm for A5).

Keep `*FoomaticRIPCommandLine` without `-sPAPERSIZE=a4`; otherwise Ghostscript
would render every page as A4 regardless of the selected paper size.

## Usage

```bash
lpr document.pdf
lp -d LJ2268 -o media=A4 document.pdf
./examples/print-test.sh
```

In a graphical print dialog, select **LJ2268**.

## How it works

```
Application / PDF
      │
      ▼
CUPS (pdftopdf / pdftops / gstoraster)
      │
      ▼
rastertoricohlhpl  (JBIG T.85 + LHPL framing)
      │
      ▼
CUPS USB backend  ──►  Lenovo LJ2268 (USB 17ef:5439)
```

The filter emits:

- PJL job header with `@PJL ENTER LANGUAGE=LHPL`,
- 64-byte `@sj` / `@sp` / `@ep` command frames with XOR checksum,
- ITU-T T.85 JBIG compressed raster with 128-line stripes (L0=128),
- 128 blank top padding lines.

See [docs/protocol-notes.md](docs/protocol-notes.md) for the frame layout.

## Troubleshooting

See [docs/troubleshooting.md](docs/troubleshooting.md). Common causes of
"CUPS says completed but nothing prints":

1. Wrong driver (a PCL/PostScript/brlaser queue instead of the LHPL filter).
2. An unstable USB connection through a hub; direct connection to the host is
   recommended.
3. A filter installed outside CUPS's trusted filter directory, which CUPS
   rejects with an "unsafe permissions" error.
4. The printer is off, asleep, or CUPS is sending to a stale device URI.

If you cannot use system-wide installation (no root), see
[docs/no-root-install.md](docs/no-root-install.md).

## Uninstall

```bash
sudo ./uninstall.sh
```

## License and credits

This repository's installer, scripts, documentation and Lenovo PPD files are
MIT licensed (see [LICENSE](LICENSE)).

The LHPL filter is provided by
[ricoh-universal-ddst-driver](https://github.com/ankitsingh99/ricoh-universal-ddst-driver),
copyright Aryan Kushwaha and Ankit Kumar Singh and contributors, MIT licensed
for its own code. That project bundles JBIG-KIT 2.1 (`jbig/jbig85.c`,
`jbig/jbig_ar.c`), copyright Markus Kuhn, under GPL-2.0-or-later. This repository
does not redistribute those files; `install.sh` fetches them during installation.
The compiled filter therefore contains GPL-licensed JBIG-KIT code; redistributing
the binary requires complying with GPL-2.0-or-later. See
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Links

- Upstream filter and protocol documentation:
  <https://github.com/ankitsingh99/ricoh-universal-ddst-driver>
- LJ2268 issue reports and hardware notes: please open an issue in this
  repository and include your CUPS version, `lpstat -v`, and relevant lines
  from `/var/log/cups/error_log`.
