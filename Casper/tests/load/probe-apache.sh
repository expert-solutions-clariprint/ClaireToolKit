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
cc -ffunction-sections -fdata-sections -Wl,--gc-sections -I/tmp \
    -I"$(apxs -q INCLUDEDIR)" $(apr-1-config --includes) \
    /srv/casper/load/refusal.c -o refusal
timeout 3 ./refusal
exec python3 -Bu /srv/casper/load/apache.py probe
