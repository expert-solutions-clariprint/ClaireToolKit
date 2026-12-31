#!/bin/sh
# Linux CI, with a pinned XL CLAIRE archive supplied as the only argument.
set -eu
archive=$(realpath "$1")
echo "cbbc9b21493f8b968eee99a2717fc1c5df5acefdf84ff32b5dbc81825804be58  $archive" | sha256sum -c -
cd "$(dirname "$0")/.."
work=$(mktemp -d)
mkdir "$work/install"
tar -xzf "$archive" -C "$work"
(
  cd "$work/xlclaire-v3.7.8"
  ./configure --prefix="$work/install"
  make -j2
  make install
)
set -- "$work"/install/claire/claire-v3.7.8/*/bin/claire
test "$#" -eq 1 && test -x "$1" || exit 1
export PATH="$(dirname "$1"):$PATH"
mkdir "$work/choco"
cp -R init.cl source "$work/choco/"
(
  cd "$work/choco"
  claire -s 6 6 -qonerror -os 3 -cls -cm
)
python3 tests/site.py --binary "$work"/choco/Linux-*/choco
