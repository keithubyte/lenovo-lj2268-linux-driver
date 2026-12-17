# Troubleshooting

## Queue says "Job completed" but no paper comes out

Check which driver the queue is using:

```bash
lpstat -v LJ2268
lpoptions -p LJ2268 | tr ' ' '\n' | grep -E 'make-and-model|device-uri'
```

The model should be `Lenovo LJ2268 LHPL` (or the foomatic variant), and the
device should be `usb://Lenovo/LJ2268?serial=...`.

If the queue is using a generic PCL/PostScript/brlaser driver, its output is
either in the wrong language or lacks a raster path. Re-run `sudo ./install.sh`.

## Check the CUPS job log

```bash
lpstat -o
grep -a "\[Job 123\]" /var/log/cups/error_log | tail -50
```

Replace `123` with the job number from `lpstat -o`.

Look for:

- `PAGE: 1 1` and `Sent N bytes...` from the filter,
- `PID ... (/usr/lib/cups/backend/usb) exited with no errors`,
- `Job completed`.

If the filter never runs, check that the PPD is the one this repo installed.

## USB connection problems (`error -71`, stalls around 57344 bytes)

In one real-world case the printer was connected through two cascading USB
hubs (VIA + Genesys Logic). The kernel logged:

```
usb ...: device descriptor read/64, error -71
usb ...: device not accepting address ..., error -71
```

The job stalled at 57,344 bytes (7 × 8192) and the printer disappeared from the
USB bus. Connecting the printer directly to a host USB port fixed the transport.
If printing is flaky, check:

```bash
dmesg | grep -iE 'usb|17ef|usblp'
```

and avoid hubs where possible.

## `CUPS rejects the filter with "unsafe permissions"`

CUPS requires printer filters to be owned by root and not writable by group or
others. If the filter lives in a user directory (for example after a rootless
set-up), CUPS may report:

```
文件“/path/to/rastertoricohlhpl”带有不安全的权限许可 (0100755/uid=1000/gid=1000)
```

Install it into `/usr/lib/cups/filter/` as root using `sudo ./install.sh`, or
see [no-root-install.md](no-root-install.md) for the workaround.

## Missing filters or drivers

Install the standard CUPS filter stack:

```bash
sudo apt install -y cups cups-client cups-filters ghostscript
```

The `standard` variant needs CUPS's raster filters (`gstoraster`, etc.); the
`foomatic` variant needs `foomatic-rip` and `gs`.

## Queue paused / jobs held

```bash
cupsenable LJ2268
cupsaccept LJ2268
lpstat -p LJ2268
```

If the printer was unplugged, reconnect it and check `lpstat -v` still shows
the expected URI. The serial-number URI should remain stable across replugging.

## `foomatic-rip` silently truncates a long PPD command

`foomatic-rip` reads PPD lines with a 256-byte buffer. Keep the
`*FoomaticRIPCommandLine` line under 255 bytes (the provided foomatic PPD is).
If you customize the filter path, avoid very long directory names.

## `usblp` conflicts (advanced)

In some setups the `usblp` kernel driver can interfere with the CUPS USB
backend. Try (as root):

```bash
modprobe -r usblp
```

Then replug the printer or restart CUPS. This is only a diagnostic; normal CUPS
installations normally detach `usblp` automatically.

## Known limitations

- LJ2268 is a single-sided printer; duplex is not available.
- The tested configuration is A4 and A5 at 600 dpi, grayscale/monochrome.
- 1200 dpi and Letter/Legal are not verified by this project.
- No official Lenovo Linux driver exists for this model; this is a community
  solution built on the LHPL protocol.
