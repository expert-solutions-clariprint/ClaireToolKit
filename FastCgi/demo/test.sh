#!/bin/sh
set -eu
cd "$(dirname "$0")"
url="http://127.0.0.1:${WCL_PORT:-18087}/"
check() {
    method=$1
    expected=$2
    shift 2
    body=$(curl --compressed -fsS --max-time 8 "$@")
    printf '%s' "$body" | grep -Fq "<code>$method</code>"
    printf '%s' "$body" | grep -Fq "$expected"
    case "$body" in *'WCL fatal error'*|*'Report attached by the Wcl debugger'*) exit 1 ;; esac
    echo "$method OK"
}
received='Param&egrave;tre re&ccedil;u'
check GET 'En attente du test' "$url"
check GET "$received" "${url}?test=1"
check POST "$received" -d test=1 "$url"
check GET 'En attente du test' "$url"
test "$(curl -sS --max-time 8 -o /dev/null -w '%{http_code}' "${url}autre")" = 404
echo 'Route inconnue OK'
if [ -n "${WCL_NATIVE_BIN:-}" ]; then
    cgi=$(REQUEST_METHOD=GET QUERY_STRING=test=1 "$WCL_NATIVE_BIN" -wcl "$PWD/index.wcl")
else
    cgi=$(docker compose exec -T -e REQUEST_METHOD=GET -e QUERY_STRING=test=1 \
    wcl wcl-demo -wcl /srv/demo/index.wcl)
fi
printf '%s' "$cgi" | grep -Fq "$received"
echo 'WCL classique OK'
