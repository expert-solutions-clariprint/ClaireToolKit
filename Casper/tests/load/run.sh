#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh run.sh [arm64|amd64]" >&2; exit 2 ;; esac
mode=${2:-default}
case "$mode" in default|matrix|pending) ;; *) echo "Expected default, matrix or pending" >&2; exit 2 ;; esac
image="casper-load-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target casper-load -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --network none --rm --platform "linux/$arch" "$image" timeout 240 sh -ec \
    'uname -m; casper -qonerror -f test.cl -q; python3 -B load/test_pending.py; exec python3 -u load/bench.py "$1"' sh "$mode"
