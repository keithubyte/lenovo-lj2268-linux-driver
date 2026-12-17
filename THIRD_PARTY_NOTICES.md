# Third-party notices

## ricoh-universal-ddst-driver

The LHPL filter (`rastertoricohlhpl`) and the base PPD layout come from:

- Project: <https://github.com/ankitsingh99/ricoh-universal-ddst-driver>
- Pinned commit: `9cb929eabb2f5085c83b2b88e5eee6a479b70b1d`
- License: MIT (project code)
- Copyright (c) 2026 Aryan Kushwaha (funinkina)
- Copyright (c) 2026 Ankit Kumar Singh (ankitsingh99) and contributors

LHPL / Lenovo LJ2268 verification in the upstream project was performed by
Hongbin Yu ([@glamic](https://github.com/glamic)) on macOS Apple Silicon; this
repository adds Linux packaging and an Ubuntu 26.04 verification.

MIT License text from the upstream project:

```
MIT License

Copyright (c) 2026 Aryan Kushwaha (funinkina)
Copyright (c) 2026 Ankit Kumar Singh (ankitsingh99) and contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## JBIG-KIT 2.1 (inside the upstream project)

The upstream filter bundles JBIG-KIT 2.1 by Markus Kuhn:

- Files: `jbig/jbig85.c`, `jbig/jbig85.h`, `jbig/jbig_ar.c`, `jbig/jbig_ar.h`
- Copyright 1995-2014 Markus Kuhn
- License: GPL-2.0-or-later (see the headers in those files)

This repository does **not** redistribute those JBIG files. `install.sh`
fetches the upstream source at install time and compiles the filter locally.
The resulting `rastertoricohlhpl` binary contains GPL-2.0-or-later code; if you
redistribute that binary, you must comply with the GPL (including providing the
corresponding source, which is available from the upstream project).

## CUPS / Ghostscript / foomatic-rip

These are separate system packages distributed under their own licenses and are
not bundled by this repository.
