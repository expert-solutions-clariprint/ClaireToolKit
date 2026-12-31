#!/bin/sh
# Guest only. Never signal a service or power off outside this test VM.
set -eu
grep -qw 'wcl.bootcheck=1' /proc/cmdline || exit 1
test "$(cat /proc/1/comm)" = systemd
finish() {
    if [ "$?" -ne 0 ]; then
        echo 'WCL-BOOT FAILED'
        systemctl status wcl nginx apache2 --no-pager || :
        journalctl -u wcl -u nginx -u apache2 --no-pager -n 40 || :
    fi
    systemctl poweroff --no-block
}
trap finish EXIT
property() { systemctl show -p "$1" --value wcl.service; }
url=http://127.0.0.1:18089/
apache=http://127.0.0.1:18090/
jar=/var/tmp/boot-cookies
boot=$(cat /proc/sys/kernel/random/boot_id)
echo "WCL-BOOT $(uname -m) $(uname -r) PID1=systemd id=$boot"
systemctl is-enabled wcl nginx apache2
systemctl is-active wcl nginx apache2
test "$(property NRestarts)" = 0
test "$(stat -c '%U:%G:%a' /run/wcl/wcl.sock)" = wcl:www-data:770
if test -f /var/tmp/first-boot; then
    test "$(cat /var/tmp/first-boot)" != "$boot"
    test "$(curl -fsS --max-time 8 -b "$jar" "$url")" = 'GET 5 no'
    test "$(curl -fsS --max-time 8 -b "$jar" "$apache")" = 'GET 6 no'
    echo 'WCL-BOOT PASS second'
    exit 0
fi
test "$(curl -fsS --max-time 8 -c "$jar" "$url")" = 'GET 1 no'
test "$(curl -fsS --max-time 8 -b "$jar" -d test=1 "$apache")" = 'POST 2 yes'
old=$(property MainPID)
test "$old" -gt 1
children=$(cat "/proc/$old/task/$old/children")
echo "WCL-BOOT HTTP OK master=$old children=$children"
systemctl kill --kill-whom=main --signal=KILL wcl.service
for i in $(seq 1 100); do
    new=$(property MainPID)
    if [ "$new" -gt 1 ] && [ "$new" != "$old" ] && test -S /run/wcl/wcl.sock; then
        break
    fi
    sleep 0.2
done
test "$new" -gt 1 && test "$new" != "$old" || exit 1
test "$(property NRestarts)" = 1
for pid in $children; do test ! -e "/proc/$pid"; done
test "$(curl -fsS --max-time 8 -b "$jar" -d test=1 "$url")" = 'POST 3 yes'
test "$(curl -fsS --max-time 8 -b "$jar" "$apache")" = 'GET 4 no'
echo "WCL-BOOT recovered master=$new NRestarts=1 HTTP OK"
systemctl stop wcl
sleep 3
test "$(property ActiveState)" = inactive
test ! -e /run/wcl/wcl.sock
echo "$boot" >/var/tmp/first-boot
echo 'WCL-BOOT PASS first'
