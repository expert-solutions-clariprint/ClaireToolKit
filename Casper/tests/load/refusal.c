// Exercise the production reader with the peer's write side still open.
#include "mod_wcl.c"
#include <assert.h>

static void check_reply(const char *reply, int expected)
{
    int pair[2];
    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, pair) == 0);
    if (*reply)
        assert(write(pair[1], reply, strlen(reply)) == (ssize_t)strlen(reply));
    assert(shutdown(pair[1], SHUT_RD) == 0);
    assert(casper_send(pair[0], "x", 1) == -1 && errno == EPIPE);
    assert(casper_refused(pair[0]) == expected);
    close(pair[0]);
    close(pair[1]);
}

int main(void)
{
    signal(SIGPIPE, SIG_IGN);
    check_reply("", 0);
    check_reply("Status: 503 Service Unavailable\r\n", 0);
    check_reply("Status: 500 Service Unavailable\r\nContent-Type: text/plain\r\nContent-Length: 0\r\n\r\n", 0);
    check_reply("Status: 503 Service Unavailable\r\nContent-Type: text/plain\r\nContent-Length: 0\r\n\r\n", 1);
    puts("4 EPIPE checks passed");
    return 0;
}
