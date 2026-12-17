# Patches

- `upstream-lhpl-a5.patch` applies cleanly to
  `ricoh-universal-ddst-driver` commit
  `9cb929eabb2f5085c83b2b88e5eee6a479b70b1d`.

It modifies `rastertoricohlhpl.c` (MIT licensed upstream code) to:

- derive the physical page size from the CUPS raster instead of hardcoding A4,
- map A4/A5/Letter/Legal to exact 0.1 mm dimensions,
- shift narrower-paper content right by half the A4/A5 width difference so that
  A5 pages are not clipped on the left.

`install.sh` applies this patch automatically after fetching the pinned upstream
source, and skips it if the source is already patched.
