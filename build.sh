#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build/cache
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/WindowInfo.swift Sources/Desktops.swift Sources/Store.swift Tests/main.swift -o .build/tests
.build/tests
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/*.swift -o .build/smash

# The newest build is always smash.app, the only app in this folder. The
# previous one moves to archive/smash-YYYY-MM-DD-VV-local.app: the day it was
# built and the next two-digit number for that day. Archives are never deleted here.
sums=archive/SHA256SUMS
previous=""
if [ -d smash.app ]; then
    built=smash.app/Contents/MacOS/smash
    if [ -f "$built" ]; then day=$(date -r "$built" +%Y-%m-%d); else day=$(date +%Y-%m-%d); fi
    mkdir -p archive
    highest=0
    for used in $(ls -d archive/smash-"$day"-*-local.app 2>/dev/null | sed -E "s|^archive/smash-$day-([0-9]+)-local\.app$|\1|" | grep -E '^[0-9]+$'); do
        if [ $((10#$used)) -gt "$highest" ]; then highest=$((10#$used)); fi
    done
    previous="archive/smash-$day-$(printf '%02d' $((highest + 1)))-local.app"
    mv smash.app "$previous"
    if [ -f "$previous/Contents/MacOS/smash" ]; then shasum -a 256 "$previous/Contents/MacOS/smash" >> "$sums"; fi
fi

bundle=smash.app/Contents
mkdir -p "$bundle/MacOS"
cp Info.plist "$bundle/"
cp .build/smash "$bundle/MacOS/"
codesign --force --sign - smash.app
codesign --verify --strict smash.app
touch smash.app # Finder shows the folder's date; copying files into it does not change that
"$bundle/MacOS/smash" --test-menu

echo
if [ -n "$previous" ]; then
    echo "Previous build kept as $previous"
    grep -F "  $previous/" "$sums" | tail -1 || echo "  (no executable to checksum)"
fi
echo "New build smash.app"
shasum -a 256 "$bundle/MacOS/smash"
echo "Checksums of archived builds: $sums"
echo "Running smash: shasum -a 256 \"\$(ps -o comm= -p \"\$(pgrep -x smash)\")\""
