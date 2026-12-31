#!/bin/sh
set -eu
cd "$(dirname "$0")/../../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh boot-test.sh [arm64|amd64]" >&2; exit 2 ;; esac
tests=FastCgi/deploy/debian/tests
guest=wcl-boot-root:$arch-$$
runner=wcl-qemu:$$
container=
cleanup() {
    if [ -n "$container" ]; then docker rm "$container" >/dev/null; fi
    docker image rm "$guest" "$runner" >/dev/null 2>&1 || :
}
trap cleanup EXIT
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target boot-root -t "$guest" .
docker build -t "$runner" -f "$tests/Dockerfile.qemu" "$tests"
container=$(docker create --platform "linux/$arch" "$guest")
docker export "$container" | docker run --rm -i --network none "$runner" "$arch"
