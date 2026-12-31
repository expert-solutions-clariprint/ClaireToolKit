#!/bin/sh
set -eu
uname -m
systemd-analyze verify /etc/systemd/system/wcl.service
nginx -t
apache2ctl configtest

# Docker has no system manager here. Mirror the simple directives of the
# shipped unit and run its actual commands with the configured identity.
unit=/etc/systemd/system/wcl.service
setting() { sed -n "s/^$1=//p" "$unit"; }
user=$(setting User)
group=$(setting Group)
runtime=/run/$(setting RuntimeDirectory)
state=/var/lib/$(setting StateDirectory)
install -d -o "$user" -g "$group" -m "$(setting RuntimeDirectoryMode)" "$runtime"
install -d -o "$user" -g "$group" -m "$(setting StateDirectoryMode)" "$state"
nginx
apache2ctl start
cd "$(setting WorkingDirectory)"
start() {
    (
        umask "$(setting UMask)"
        for variable in $(setting Environment); do export "$variable"; done
        setpriv --reuid="$user" --regid="$group" --init-groups --no-new-privs $(setting ExecStartPre)
        exec setpriv --reuid="$user" --regid="$group" --init-groups --no-new-privs $(setting ExecStart)
    ) >/tmp/wcl.log 2>&1 &
    pid=$!
    for i in $(seq 1 100); do
        if test -S "$runtime/wcl.sock"; then break; fi
        sleep 0.05
    done
    test "$(stat -c '%U:%G:%a' "$runtime/wcl.sock")" = "$user:$group:770"
    test "$(stat -c %a "$runtime/uploads")" = 700
}
stop() {
    kill -TERM "$pid"
    wait "$pid"
    test ! -e "$runtime/wcl.sock"
}
trap 'tail -20 /tmp/wcl.log; tail -10 /var/log/nginx/error.log; tail -10 /var/log/apache2/error.log' EXIT
for port in 18089 18090; do
    url=http://127.0.0.1:$port/
    start
    test "$(curl -fsS -c /tmp/cookies "$url")" = 'GET 1 no'
    test "$(curl -fsS -b /tmp/cookies -d test=1 "$url")" = 'POST 2 yes'
    test "$(curl -sS -o /dev/null -w '%{http_code}' "${url}index.wcl")" = 404
    test "$(curl -sS -o /dev/null -w '%{http_code}' "${url}other")" = 404
    /bin/kill -HUP "$pid"
    test "$(curl -fsS -b /tmp/cookies "${url}?test=1")" = 'GET 3 yes'
    stop
    start
    test "$(curl -fsS -b /tmp/cookies "$url")" = 'GET 4 no'
    stop
done
if [ "${1:-check}" = load ]; then
    start
    ss -xln | grep -E "State|/run/wcl/wcl.sock"
    python3 /load.py
    stop
fi
apache2ctl stop
nginx -s quit
trap - EXIT
echo 'WCL + Nginx + Apache OK (socket, GET, POST, 404, HUP, TERM, session après redémarrage)'
