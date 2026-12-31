#ifndef FAST_CGI_WATCH_H
#define FAST_CGI_WATCH_H

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <signal.h>
#include <sys/stat.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef __APPLE__
#include <crt_externs.h>
#include <mach-o/dyld.h>
#endif

namespace fcgi_watch {
static char executable[PATH_MAX];
static char **args;
static struct stat baseline, pending;
static bool candidate;
static long long next_check, drain_until;
static const int probe_ready = 85;
static const char handoff[] = "CLAIRE_FASTCGI_LISTENER";

static bool command_line() {
#ifdef __APPLE__
    char path[PATH_MAX];
    uint32_t size = sizeof(path);
    args = *_NSGetArgv();
    return !_NSGetExecutablePath(path, &size) && realpath(path, executable);
#elif defined(__linux__)
    if (!realpath("/proc/self/exe", executable)) return false;
    FILE *input = fopen("/proc/self/cmdline", "rb");
    if (!input) return false;
    size_t count = 0;
    for (;;) {
        char *arg = NULL;
        size_t size = 0;
        if (getdelim(&arg, &size, 0, input) < 0) { free(arg); break; }
        char **more = (char **)realloc(args, (count + 2) * sizeof(char *));
        if (!more) { free(arg); fclose(input); return false; }
        args = more;
        args[count++] = arg;
        args[count] = NULL;
    }
    bool ok = count && feof(input);
    fclose(input);
    return ok;
#else
    return false;
#endif
}

// -1: initial bind. -2: fail closed rather than binding a second listener.
static int start() {
    if (!command_line() || stat(executable, &baseline)) { perror("FastCGI: executable"); return -2; }
    const char *value = getenv(handoff);
    if (!value) return -1;
    int pid, fd, type, probe = 0;
    socklen_t len = sizeof(type);
    struct sockaddr_storage address;
    socklen_t addrlen = sizeof(address);
    if (sscanf(value, "%d:%d:%d", &pid, &fd, &probe) < 2 || pid != getpid() || fd < 3 ||
        getsockopt(fd, SOL_SOCKET, SO_TYPE, &type, &len) || type != SOCK_STREAM ||
        getsockname(fd, (struct sockaddr *)&address, &addrlen))
        return -2;
#ifdef __linux__
    // Darwin does not implement SO_ACCEPTCONN for these sockets.
    int listening;
    len = sizeof(listening);
    if (getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &listening, &len) || !listening)
        return -2;
#endif
    // Stop the development probe before it can accept any requests.
    if (probe) _exit(probe_ready);
    unsetenv(handoff);
    fprintf(stderr, "FastCGI: resumed pid=%d fd=%d\n", pid, fd);
    return fd;
}

static bool same(const struct stat &a, const struct stat &b) {
#ifdef __APPLE__
    bool ns = a.st_mtimespec.tv_nsec == b.st_mtimespec.tv_nsec;
#else
    bool ns = a.st_mtim.tv_nsec == b.st_mtim.tv_nsec;
#endif
    return ns && a.st_dev == b.st_dev && a.st_ino == b.st_ino &&
           a.st_size == b.st_size && a.st_mtime == b.st_mtime;
}

static bool inspect(struct stat &s) {
    return !stat(executable, &s) && S_ISREG(s.st_mode) && s.st_size > 0 &&
           !access(executable, X_OK);
}

static bool changed(long long now) {
    if (now < next_check) return false;
    next_check = now + 500;
    struct stat s;
    if (!inspect(s) || same(s, baseline)) {
        candidate = false;
        return false;
    }
    if (candidate && same(s, pending)) return true;
    pending = s;
    candidate = true;
    return false;
}

// Development only. Exercise initialization in a disposable process before
// replacing the master. An ordinary early exit (even status 0) is not ready.
static bool starts(int fd) {
    pid_t pid = fork();
    if (pid < 0) { perror("FastCGI: fork"); return false; }
    if (pid == 0) {
        char value[64];
        snprintf(value, sizeof(value), "%d:%d:1", (int)getpid(), fd);
        if (setenv(handoff, value, 1) == 0) execv(executable, args);
        perror("FastCGI: probe exec");
        _exit(1);
    }
    for (int i = 0; i < 150; ++i) {
        int status;
        pid_t result = waitpid(pid, &status, WNOHANG);
        if (result == pid)
            return WIFEXITED(status) && WEXITSTATUS(status) == probe_ready;
        if (result < 0 && errno != EINTR) return false;
        usleep(20000);
    }
    kill(pid, SIGKILL);
    while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}
    return false;
}

// Pass the listener through exec. Keep the current image if execv fails.
static void replace_image(int fd) {
    struct stat s;
    candidate = false;
    drain_until = 0;
    if (!inspect(s) || !same(s, pending)) return;
    int flags = fcntl(fd, F_GETFD);
    char value[64];
    snprintf(value, sizeof(value), "%d:%d", (int)getpid(), fd);
    if (flags < 0 || fcntl(fd, F_SETFD, flags & ~FD_CLOEXEC)) {
        perror("FastCGI: listener");
        return;
    }
    bool ready = starts(fd);
    if (!ready || !inspect(s) || !same(s, pending)) {
        fcntl(fd, F_SETFD, flags);
        if (!ready) {
            baseline = pending;
            fprintf(stderr, "FastCGI: startup failed, keeping current version\n");
        }
        return;
    }
    if (setenv(handoff, value, 1) == 0) execv(executable, args);
    int failure = errno;
    unsetenv(handoff);
    fcntl(fd, F_SETFD, flags);
    fprintf(stderr, "FastCGI: reload failed: %s\n", strerror(failure));
    if (failure != ETXTBSY && failure != EINTR) baseline = s;
}
}
#endif
