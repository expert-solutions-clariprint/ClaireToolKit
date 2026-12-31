#!/bin/sh
set -eu
cd "$(dirname "$0")/../../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh tests/run.sh [arm64|amd64]" >&2; exit 2 ;; esac
image="wcl-linux-check-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target linux-check -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --rm --network none --platform "linux/$arch" "$image" timeout 45 sh /check.sh
