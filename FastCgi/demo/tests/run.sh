#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export COMPOSE_PROJECT_NAME="claire-fcgi-check-$$"
export COMPOSE_FILE=compose.yaml:tests/compose.yaml
if [ "${1:-}" = --watch-dev ]; then
    export COMPOSE_FILE="$COMPOSE_FILE:tests/watch.yaml"
fi
export WCL_PORT=0
cleanup() {
    docker compose down --timeout 2 --rmi local
}
trap cleanup EXIT
docker compose up -d --build
docker compose exec -T wcl uname -m || { docker compose logs --tail 10; exit 1; }
address=$(docker compose port nginx 80)
port=${address##*:}
attempt=0
until curl -fsS --max-time 2 "http://127.0.0.1:$port/" >/dev/null 2>&1; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 15 ]; then
        docker compose logs --tail 20
        exit 1
    fi
    sleep 1
done
WCL_PORT="$port" sh test.sh
docker compose exec -T wcl wcl-demo -qonerror -f /srv/unit/test.cl -q
case "${1:-}" in
    "") WCL_PORT="$port" python3 tests/regression.py
        WCL_PORT="$port" python3 -B tests/session_probe.py
        WCL_PORT="$port" python3 -B tests/lifecycle.py ;;
    --watch-dev) WCL_PORT="$port" python3 -B tests/watch.py ;;
    --sessions) WCL_PORT="$port" python3 -B tests/session_probe.py ;;
    *) echo "Usage: sh tests/run.sh [--sessions|--watch-dev]" >&2; exit 2 ;;
esac
