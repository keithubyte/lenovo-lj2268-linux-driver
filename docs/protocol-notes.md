# LHPL protocol notes

These notes summarize the protocol implemented by `rastertoricohlhpl` in the
upstream project and confirmed against Windows captures of the Lenovo LJ2268.

## Job stream

The job is wrapped in PJL:

```
ESC %-12345X @PJL JOB NAME=PRINTER
@PJL SET JOBATTR=HST:...
@PJL SET JOBATTR=USR:...
@PJL SET JOBATTR=DOC:...
@PJL SET DUPLEX=OFF
@PJL SET MEDIASOURCE=0
@PJL SET MDPXS=0
@PJL SET BITSPERPIXEL=1
@PJL SET COPIES=1
@PJL SET RESOLUTION=600
@PJL SET RENDERMODE=GRAYSCALE
@PJL ENTER LANGUAGE=LHPL
```

The body contains fixed 64-byte binary frames followed by compressed page data:

```
ESC LH @sj  ...   start job (64 bytes, XOR checksum in last byte)
ESC LH @sp  ...   start page (64 bytes, XOR checksum in last byte)
<JBIG T.85 data>
ESC LH @ep  ...   end page (64 bytes, XOR checksum in last byte)
```

End of job:

```
@PJL EOJ
ESC %-12345X
```

Every frame uses the same checksum rule: `frame[63]` is the XOR of
`frame[0..62]`.

## `@sp` page header fields (frame starts at `ESC`)

| Offset | Size | Meaning |
|---:|---:|---|
| 0 | 6 | ASCII prefix `ESC LH @sp` |
| 6-7 | 2 | page type/flags (`02 01`) |
| 8-11 | 4 | width in pixels, little-endian |
| 12-15 | 4 | height in pixels, little-endian |
| 16-19 | 4 | uncompressed 1-bpp bitmap size in bytes |
| 20-23 | 4 | compressed JBIG data length |
| 24-27 | 4 | compressed length repeated |
| 42-43 | 2 | resolution in dpi (600) |
| 44-47 | 4 | engine page size: 2100, 2970 (0.1 mm units, A4) |
| 63 | 1 | XOR checksum |

Captured sample for a 600 dpi A4 test page: width 5120, height 6820,
uncompressed size 4,364,800 bytes, compressed length 4,001 bytes.

## Page sizes and A5 positioning

The upstream filter originally hardcoded the A4 physical dimensions (2100 x 2970
in 0.1 mm units). `patches/upstream-lhpl-a5.patch` derives the physical page
size from the CUPS raster header (`cupsPageSize`) and uses exact values for
common sizes:

| Size | Width/height in 0.1 mm | Example raster (600 dpi) |
|---|---|---|
| A4 | 2100 x 2970 | 5120 x 6978 |
| A5 | 1480 x 2100 | 5120 x 4920 |

The LJ2268 feeds narrower paper centered on the A4-width path. Without an
offset, A5 content is shifted left by half the width difference (31 mm) and the
left edge is clipped. The patched filter shifts pixel data right by 92 bytes
(736 px at 600 dpi) for A5; A4 output remains unchanged.

## Compressed raster

The payload is **ITU-T T.85 single-progression JBIG** with stripe height
`L0 = 128` (a 128-scanline band). The upstream filter also prepends 128 blank
top-padding lines to avoid an engine paper-feed stall. JBIG-KIT 2.1 provides the
T.85 encoder used by the upstream source.

The CLI stream is **not** PCL. Sending PJL/PCL (for example via brlaser or the
`@PJL ENTER LANGUAGE=PCL` path) is silently ignored by the LJ2268 engine; this
is why CUPS can report `Job completed` without any page being printed.

## Reference

Protocol implementation and further details:
<https://github.com/ankitsingh99/ricoh-universal-ddst-driver>

The LJ2268 reports the IEEE-1284 device ID:

```
MFG:Lenovo;CMD:GDI;MDL:LJ2268;CLS:PRINTER;CID:Lenovo_Printer_GDI;...
```
