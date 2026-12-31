#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh run.sh [arm64|amd64]" >&2; exit 2 ;; esac
mode=${2:-default}
case "$mode" in default|matrix) ;; *) echo "Expected default or matrix" >&2; exit 2 ;; esac
image="casper-load-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target casper-load -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --network none --rm --platform "linux/$arch" "$image" timeout 240 sh -ec \
    'uname -m; casper -qonerror -f test.cl -q; exec python3 -u load/bench.py "$1"' sh "$mode"
