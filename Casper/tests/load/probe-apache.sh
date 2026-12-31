#!/bin/sh
set -eu
cd /tmp
mkdir probe
cd probe
# Record failed send calls only, keeping errno and the original control flow.
sed '/int n = send(fd, data + r, len - r, 0);/a\
        if (n < 0) { int err = errno; fprintf(stderr, "WCL_SEND %s\\n", strerror(err)); errno = err; }
' ../mod_wcl.c >mod_wcl.c
grep -q WCL_SEND mod_wcl.c
apxs -c mod_wcl.c
exec python3 -Bu /srv/casper/load/apache.py probe
