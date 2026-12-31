#ifndef FAST_CGI_SUPERVISOR_H
#define FAST_CGI_SUPERVISOR_H

#include <signal.h>
#include <sys/select.h>
#include <sys/wait.h>
#include <unistd.h>
#include <errno.h>
#include <time.h>

// Single-threaded POSIX prefork server. Only the master owns the PID table.
// Signals stay blocked across fork and registration, and wake pselect atomically.
namespace fcgi_supervisor {
static const int capacity = 128;
static pid_t children[capacity];
static sigset_t original, waiting;
static volatile sig_atomic_t stopping, refresh, idle_fd = -1;

static void notify(int sig) {
    if (sig == SIGHUP) refresh = 1;
    else if (sig != SIGCHLD) stopping = stopping ? 2 : 1;
}

// Interrupt accept without touching a connection already returned by accept.
static void retire(int) {
    int saved = errno;
    int fd = idle_fd;
    idle_fd = -1;
    if (fd >= 0) close(fd);
    errno = saved;
}

static void install(int sig, void (*handler)(int)) {
    struct sigaction action = {};
    sigfillset(&action.sa_mask);
    action.sa_handler = handler;
    if (sigaction(sig, &action, NULL) < 0) { perror("sigaction"); _exit(1); }
}

static void setup() {
    sigset_t blocked;
    sigemptyset(&blocked);
    const int signals[] = {SIGTERM, SIGINT, SIGHUP, SIGCHLD};
    for (int i = 0; i < 4; ++i) sigaddset(&blocked, signals[i]);
    if (sigprocmask(SIG_BLOCK, &blocked, &original) < 0) _exit(1);
    waiting = original;
    for (int i = 0; i < 4; ++i) {
        sigdelset(&waiting, signals[i]);
        install(signals[i], notify);
    }
}

static void worker(int fd) {
    idle_fd = fd;
    install(SIGCHLD, SIG_DFL);
    install(SIGINT, retire);
    install(SIGTERM, retire);
    install(SIGHUP, retire);
    if (sigprocmask(SIG_SETMASK, &waiting, NULL) < 0) _exit(1);
}

static void accepted() {
    // No descriptor can be reused between clearing idle_fd and this close.
    sigset_t all;
    sigfillset(&all);
    sigprocmask(SIG_BLOCK, &all, NULL);
    retire(0);
    install(SIGTERM, SIG_IGN);
    install(SIGINT, SIG_IGN);
    install(SIGHUP, SIG_IGN);
    sigprocmask(SIG_SETMASK, &original, NULL);
}

static long long now_ms() {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return 1000LL * t.tv_sec + t.tv_nsec / 1000000;
}

// Return a free slot, or -1 once all children have been collected.
static int next_slot(int count, int fd) {
    static long long deadline = 0;
    using namespace fcgi_watch;
    for (;;) {
        int free_slot = -1, live = 0;
        for (int i = 0; i < count; ++i) {
            if (children[i]) {
                pid_t pid = waitpid(children[i], NULL, WNOHANG);
                if (pid > 0 || (pid < 0 && errno == ECHILD)) children[i] = 0;
            }
            if (children[i]) ++live;
            else free_slot = i;
        }
        if (stopping && !deadline) {
            close(fd);
            deadline = now_ms() + 5000;
            refresh = 1;
        }
        if (args && !stopping) {
            long long now = now_ms();
            if (!drain_until && changed(now)) {
                drain_until = now + 5000;
                refresh = 1;
                fprintf(stderr, "FastCGI: draining for reload pid=%d fd=%d\n", (int)getpid(), fd);
            }
            if (drain_until && !live) {
                sigset_t blocked;
                sigprocmask(SIG_SETMASK, &original, &blocked);
                replace_image(fd);
                sigprocmask(SIG_SETMASK, &blocked, NULL);
                refresh = 0;
                continue;
            }
            if (drain_until && now >= drain_until) {
                // A long request must not be killed for a development reload.
                drain_until = 0;
                next_check = now + 1000;
            }
        }
        if (refresh) {
            refresh = 0;
            for (int i = 0; i < count; ++i)
                if (children[i]) kill(children[i], SIGTERM);
        }
        struct timespec timeout = {};
        if (stopping) {
            if (!live) return -1;
            long long left = deadline - now_ms();
            if (left <= 0 || stopping == 2) {
                for (int i = 0; i < count; ++i)
                    if (children[i]) kill(children[i], SIGKILL);
                left = 100;
            }
            timeout.tv_sec = left / 1000;
            timeout.tv_nsec = (left % 1000) * 1000000;
        } else if (free_slot >= 0 && !drain_until) {
            // Service pending signals even under uninterrupted traffic.
            if (pselect(0, NULL, NULL, NULL, &timeout, &waiting) == 0) return free_slot;
            if (errno != EINTR) stopping = 1;
            continue;
        }
        if (!stopping && args) timeout.tv_nsec = 500000000;
        if (pselect(0, NULL, NULL, NULL, (stopping || args) ? &timeout : NULL, &waiting) < 0
            && errno != EINTR) stopping = 1;
    }
}
}
#endif
