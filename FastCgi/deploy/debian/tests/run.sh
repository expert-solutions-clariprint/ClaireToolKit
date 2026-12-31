#!/bin/sh
set -eu
cd "$(dirname "$0")/../../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh tests/run.sh [arm64|amd64]" >&2; exit 2 ;; esac
case ${2:-check} in
    check) target=linux-check; limit=45 ;;
    load|matrix) target=linux-load; limit=240 ;;
    *) echo "Usage: sh tests/run.sh [arm64|amd64] [check|load|matrix]" >&2; exit 2 ;;
esac
image="wcl-linux-check-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target "$target" -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --rm --network none --platform "linux/$arch" "$image" timeout "$limit" sh /check.sh "${2:-check}"
