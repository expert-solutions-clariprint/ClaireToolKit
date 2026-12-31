#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
arch=${1:-arm64}
case "$arch" in arm64|amd64) ;; *) echo "Usage: sh run.sh [arm64|amd64]" >&2; exit 2 ;; esac
mode=${2:-default}
case "$mode" in
    default|matrix|pending|limits|overload) target=casper-load ;;
    apache) target=casper-apache ;;
    schedule) target=casper-schedule ;;
    *) echo "Expected default, matrix, pending, limits, overload, apache or schedule" >&2; exit 2 ;;
esac
image="casper-load-$arch:$$"
docker build --platform "linux/$arch" --build-context compiler_src=FastCgi/demo/compiler \
    -f FastCgi/demo/Dockerfile --target "$target" -t "$image" .
trap 'docker image rm "$image" >/dev/null' EXIT
docker run --network none --rm --platform "linux/$arch" "$image" timeout 240 sh -ec \
    'uname -m
     casper -qonerror -f test.cl -q
     python3 -B -m unittest discover -s load
     if [ "$1" = apache ]; then
         apache2 -v
         python3 -Bu load/apache.py
         exec sh load/probe-apache.sh
     fi
     case "$1" in limits|overload) exec python3 -u "load/$1.py" ;; esac
     exec python3 -u load/bench.py "$1"' sh "$mode"
