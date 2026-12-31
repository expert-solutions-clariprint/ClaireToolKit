#!/bin/sh
# Publish only the static page and the assets it references.
set -eu
dest=${1:?Pass a new destination directory}
mkdir "$dest"
dest=$(cd "$dest" && pwd)
mkdir -p "$dest/choco/assets"
cd "$(dirname "$0")/.."
cp site/index.html "$dest/choco/index.html"
cp site/assets/main.js site/assets/mark.svg site/assets/style.css "$dest/choco/assets/"
cat > "$dest/index.html" <<'HTML'
<!doctype html>
<html lang="fr"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Choco · ClaireToolKit</title>
<meta http-equiv="refresh" content="0;url=./choco/">
</head><body><a href="./choco/">Ouvrir Choco</a></body></html>
HTML
