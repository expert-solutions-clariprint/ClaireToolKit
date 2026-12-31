#!/bin/sh
set -eu
cd "$(dirname "$0")/../../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh tests/run.sh [arm64|amd64]" >&2; exit 2 ;; esac
case ${2:-check} in
    endurance) target=linux-load; limit=720 ;;
    check) target=linux-check; limit=45 ;;
    load|matrix|stress|sustained) target=linux-load; limit=240 ;;
    *) echo "Usage: sh tests/run.sh [arm64|amd64] [check|load|matrix|stress|sustained|endurance]" >&2; exit 2 ;;
esac
case ${2:-check}:${3:-} in
    endurance:nginx|endurance:apache) ;;
    endurance:*) echo "Usage: sh tests/run.sh [arm64|amd64] endurance [nginx|apache]" >&2; exit 2 ;;
    *:) ;;
    stress:5|stress:32|stress:100|stress:256) ;;
    *) echo "Optional third argument: 5, 32, 100 or 256 (stress only)" >&2; exit 2 ;;
esac
image="wcl-linux-check-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target "$target" -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --rm --network none --platform "linux/$arch" "$image" timeout "$limit" sh /check.sh "${2:-check}" "${3:-}"
