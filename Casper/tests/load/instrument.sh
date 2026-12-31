#!/bin/sh
# Apply only to the disposable source copy in the casper-schedule-builder stage.
set -eu
test "$PWD" = /src/Casper
grep -Fq 'if (select?(10) & readable?(s))' source/main.cl
sed -i 's/"<time.h>"/"<time.h>", "schedule.h"/' init.cl
sed -i '
s/some_connection(s:listener)/some_connection(s:listener, queued:integer)/
s/some_connection(s)/some_connection(s, length(pending))/
s/if (select?(10) \& readable?(s))/externC("casper_schedule::begin(queued)"),\
    let ready := select?(10)\
    in (if ready externC("casper_schedule::end(1)") else externC("casper_schedule::end(0)"),\
        if (ready \& readable?(s))/
 /^\[some_connection(/,/else unknown\]/s/else unknown\]/else unknown)\]/
 /add_log("Child with pid ~S terminated/i\
                externC("casper_schedule::event(\\"REAP\\", child)"),
' source/main.cl

# wcl_main exits directly, before control returns to Casper.
cd ../Wcl
cp ../Casper/include/schedule.h include/
sed -i 's/"session.cl"/"session.cl", "schedule.h"/' init.cl
sed -i '/^\[wcl_main(i:port, o:port)/,/exit(0))\]/s/exit(0))\]/externC("casper_schedule::finish()"), exit(0))]/' source/cgi.cl
grep -Fq 'casper_schedule::finish()' source/cgi.cl
claire -s 6 6 -qonerror -os 3 -cls -ov -publish
