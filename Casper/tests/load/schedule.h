// Diagnostic build only. WNOWAIT leaves exit status for Casper's waitpid.
#ifndef CASPER_SCHEDULE_H
#define CASPER_SCHEDULE_H
#include <sys/wait.h>
#include <time.h>
#include <stdio.h>
#include <unistd.h>
#include <errno.h>

namespace casper_schedule {
static long long start;
static int queued, waiting;

static long long now() {
    timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) abort();
    return (long long)t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void begin(int depth) {
    queued = depth;
    if (!depth) return;
    int saved = errno;
    siginfo_t info = {};
    if (waitid(P_ALL, 0, &info, WEXITED | WNOHANG | WNOWAIT) && errno != ECHILD)
        abort();
    waiting = info.si_pid;
    errno = saved;
    start = now();
}

static void end(int ready) {
    if (queued)
        fprintf(stderr, "SELECT %lld %lld %d %d %d\n", start, now(), queued, ready, waiting);
}

static void event(const char *kind, int pid) {
    fprintf(stderr, "%s %lld %d\n", kind, now(), pid);
}
static void finish() {
    event("FINISH", getpid());
}
}
#endif
