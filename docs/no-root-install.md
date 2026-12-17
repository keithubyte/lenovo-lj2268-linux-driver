# Installing without root (advanced)

Normally run `sudo ./install.sh`. If you cannot install files into
`/usr/lib/cups/filter/`, you can approximate the working Ubuntu 26.04 setup
without root, provided your user is allowed to manage CUPS queues (for example
via the `lpadmin` group).

The approach used during the original investigation:

1. Build `rastertoricohlhpl` from an upstream checkout.
2. Put the filter in a **persistent** directory readable/executable by the CUPS
   filter user (`lp`). `/var/tmp` is convenient but systemd may clean it after
   its age limit (30 days on Ubuntu), so prefer a directory in your home or
   another persistent location.
3. If the filter is under your home directory, give the `lp` user traverse
   permission only (no read/list/write) on the home directory:
   ```bash
   setfacl -m u:lp:--x "$HOME"
   getfacl "$HOME"
   ```
   The filter itself must be mode `755` and every path component must be
   traversable by `lp`.
4. Use the foomatic PPD and point `*FoomaticRIPCommandLine` at the filter:
   ```bash
   sed "s#/usr/lib/cups/filter/rastertoricohlhpl#$HOME/.local/lib/lj2268/rastertoricohlhpl#g" \
       ppd/lenovo-lj2268-lhpl-foomatic.ppd > /tmp/lj2268.ppd
   ```
   Keep the resulting PPD line under 255 bytes; `foomatic-rip` splits longer
   PPD lines. Prefer a short path.
5. Create/update the queue (no root required if you are in `lpadmin`):
   ```bash
   lpadmin -p LJ2268 -E \
     -v 'usb://Lenovo/LJ2268?serial=VP00275213VP20052101' \
     -P /tmp/lj2268.ppd
   lpadmin -d LJ2268
   ```

This is exactly the mechanism verified in the original report: CUPS rejects a
user-owned filter in `*cupsFilter` with an "unsafe permissions" error, while
CUPS's built-in root-owned `foomatic-rip` filter executes a shell pipeline that
greeds the CUPS PostScript input with Ghostscript's CUPS raster device and
pipes it into `rastertoricohlhpl`.

Security note: granting the CUPS `lp` user execute/traverse permission on your
home directory is a small permission expansion. Review it and remove it if you
no longer need rootless printing (`setfacl -x u:lp "$HOME"`). A system-wide
root install is cleaner for production use.
