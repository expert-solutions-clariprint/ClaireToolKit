#!/bin/sh
set -eu
uname -m
systemd-analyze verify /etc/systemd/system/wcl.service
for invalid in 0 -1 abc 12x 1000000000; do
    status=0
    wcl -qonerror -listen-queue-depth "$invalid" -q >/tmp/arg.log 2>&1 || status=$?
    test "$status" = 1
    grep -q -- '-listen-queue-depth' /tmp/arg.log
done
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
        command=$(setting ExecStart)
        if [ "$#" -gt 0 ]; then
            # The final -fastcgi starts serving immediately.
            test "${command% -fastcgi}" != "$command"
            set -- ${command% -fastcgi} "$@" -fastcgi
        else
            set -- $command
        fi
        exec setpriv --reuid="$user" --regid="$group" --init-groups --no-new-privs "$@"
    ) >"$log" 2>&1 &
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
log=/tmp/wcl.log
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
case ${1:-check} in
    endurance)
        depths=default
        log=/dev/null
        sed -i 's/printf("~A ~A ~A",/printf("~A ~A ~A ~A", getpid(),/' index.wcl
        ;;
    load|sustained) depths=default ;;
    stress) depths=${2:-default} ;;
    matrix) depths="5 32 100 256" ;;
    *) depths="" ;;
esac
failed=0
for depth in $depths; do
    if [ "$depth" = default ]; then
        start
        expected=256
    else
        start -listen-queue-depth "$depth"
        expected=$depth
    fi
    actual=$(ss -xln | awk '$5 == "/run/wcl/wcl.sock" {print $4}')
    echo "depth=$depth Send-Q=$actual"
    test "$actual" = "$expected"
    if [ "$1" = endurance ]; then
        setpriv --reuid="$user" --regid="$group" --init-groups python3 /load.py endurance "$2" "$pid" || failed=1
    else
        python3 /load.py "$1" || failed=1
    fi
    stop
done
test "$failed" = 0
apache2ctl stop
nginx -s quit
trap - EXIT
echo 'WCL + Nginx + Apache OK (socket, GET, POST, 404, HUP, TERM, session après redémarrage)'
