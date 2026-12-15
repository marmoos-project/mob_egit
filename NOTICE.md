# Notices

mob_egit's own code is under the [Apache License 2.0](LICENSE). It compiles other
projects' code into your app, each under its own licence. This file lists them,
and what an app that ships them has to reproduce. It is a summary written with
care, not legal advice: the licences themselves decide.

## What is compiled

| Library | Version | Licence | In the app |
|---|---|---|---|
| [egit](https://github.com/saleyn/egit), its `c_src/` | the commit in `mix.lock` | Apache-2.0; parts derived from libgit2's examples, CC0-1.0 | Android, iOS |
| [libgit2](https://github.com/libgit2/libgit2) | 1.9.7 | GPL-2.0-only, with a linking exception | Android, iOS |
| [mbedTLS](https://github.com/Mbed-TLS/mbedtls) | 3.6.7 | Apache-2.0, chosen over GPL-2.0-or-later | Android. iOS uses the system's SecureTransport, and the linker leaves mbedTLS out |

libgit2's authors add this to the GPL, at the top of its
[COPYING](https://github.com/libgit2/libgit2/blob/v1.9.7/COPYING):

> In addition to the permissions in the GNU General Public License, the authors
> give you unlimited permission to link the compiled version of this library into
> combinations with other programs, and to distribute those combinations without
> any restriction coming from the use of this file. (The General Public License
> restrictions do apply in other respects; for example, they cover modification of
> the file, and distribution when not linked into a combined executable.)

So linking libgit2 doesn't put your app under the GPL, closed source included. If
you change libgit2 itself, the changed sources fall under the GPL.

### Bundled in libgit2

libgit2 contains code of other origins. This is what the build compiles:

| Code | Where, in `vendor/libgit2` | Licence | Text |
|---|---|---|---|
| xdiff, by Davide Libenzi and others | `deps/xdiff` | LGPL-2.1-or-later | `COPYING` |
| xdiff's histogram diff, from JGit, © Google Inc. | `deps/xdiff/xhistogram.c` | Eclipse Distribution License 1.0 (BSD-3-Clause) | [below](#eclipse-distribution-license-10) |
| llhttp, © Fedor Indutny | `deps/llhttp` | MIT | `COPYING` |
| SHA1DC, © Marc Stevens, Dan Shumow | `src/util/hash/sha1dc` | MIT | `COPYING` |
| SHA-256 of RFC 6234, © IETF Trust | `src/util/hash/rfc6234` | BSD-3-Clause | `COPYING` |
| wildmatch, © Rich Salz | `src/util/wildmatch.c` | BSD-style, with an acknowledgement | `COPYING` |
| `basename_r`, © The Android Open Source Project | `src/util/fs_path.c` | BSD-2-Clause | `COPYING` |
| BSD `bsearch`, © Regents of the University of California | `src/util/util.c` | BSD-3-Clause | [below](#bsd-license) |
| khash, © Attractive Chaos | `src/util/hashmap.h` | MIT | [below](#mit-license) |
| utf8proc, © Public Software Group e. V. | `src/util/utf8.c` | MIT | [below](#mit-license) |
| Timsort, © Christopher Swenson, Vicent Marti | `src/util/tsort.c` | MIT | [below](#mit-license) |
| xoshiro256\*\*, by David Blackman and Sebastiano Vigna | `src/util/rand.c` | CC0-1.0 | `COPYING` |
| MurmurHash3, by Austin Appleby | `src/util/util.c` | public domain | none |

libgit2's `COPYING` also covers code that this build leaves out: zlib (the
system's is used), PCRE2, ntlmclient, the OpenSSL and WinHTTP definitions, and
the Clar test framework.

## What your app has to reproduce

In its "Open source licences" screen, or in another document that comes with it:

1. **libgit2**: its whole `COPYING`, which holds the GPL, the exception, and the
   texts marked `COPYING` above. It is in `deps/mob_egit/vendor/libgit2`.
2. **The texts at the end of this file**, which `COPYING` doesn't have.
3. **This sentence**, which wildmatch's licence asks for: "This product includes
   software developed by Rich Salz".
4. **mbedTLS, egit and mob_egit**: their names and the
   [Apache License 2.0](LICENSE). One copy serves the three. None of them has a
   `NOTICE` file to carry over.

**xdiff asks for more.** Its files are under the LGPL, and libgit2's `COPYING`
doesn't mention them, nor say that the exception covers them. For a program
linked statically with such a library, as your app is, section 6 of the LGPL 2.1
asks you to say that the library is used, to give its text and its source, and to
let people relink the program with a modified version of it. The source is in the
[libgit2 repository](https://github.com/libgit2/libgit2/tree/v1.9.7/deps/xdiff).
For an app whose own source is closed, get advice on the relinking part.

## Texts

### Eclipse Distribution License 1.0

For `deps/xdiff/xhistogram.c`:

```text
Copyright (C) 2010, Google Inc.
and other copyright owners as documented in JGit's IP log.

This program and the accompanying materials are made available
under the terms of the Eclipse Distribution License v1.0 which
accompanies this distribution, is reproduced below, and is
available at http://www.eclipse.org/org/documents/edl-v10.php

All rights reserved.

Redistribution and use in source and binary forms, with or
without modification, are permitted provided that the following
conditions are met:

- Redistributions of source code must retain the above copyright
  notice, this list of conditions and the following disclaimer.

- Redistributions in binary form must reproduce the above
  copyright notice, this list of conditions and the following
  disclaimer in the documentation and/or other materials provided
  with the distribution.

- Neither the name of the Eclipse Foundation, Inc. nor the
  names of its contributors may be used to endorse or promote
  products derived from this software without specific prior
  written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND
CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES
OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR
CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT
NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT,
STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF
ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

### BSD License

For `bsearch`, in `src/util/util.c`:

```text
Copyright (c) 1990 Regents of the University of California.
All rights reserved.
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:
1. Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.
2. Redistributions in binary form must reproduce the above copyright
notice, this list of conditions and the following disclaimer in the
documentation and/or other materials provided with the distribution.
3. [rescinded 22 July 1999]
4. Neither the name of the University nor the names of its contributors
may be used to endorse or promote products derived from this software
without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE REGENTS AND CONTRIBUTORS ``AS IS'' AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE REGENTS OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS
OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY
OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF
SUCH DAMAGE.
```

### MIT License

For khash, utf8proc and Timsort:

```text
khash:    Copyright (c) 2008, 2009, 2011 by Attractive Chaos <attractor@live.co.uk>
utf8proc: Copyright (c) 2009 Public Software Group e. V., Berlin, Germany
Timsort:  Copyright (c) 2010 Christopher Swenson
          Copyright (c) 2011 Vicent Marti

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS
BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN
ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
