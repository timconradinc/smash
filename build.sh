#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build/cache
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/WindowInfo.swift Sources/Desktops.swift Sources/Store.swift Tests/main.swift -o .build/tests
.build/tests
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/*.swift -o .build/smash

# The newest build is always smash.app. The previous one is renamed
# smash-YYYY-MM-DD-vN.app: the day it was built, and one more than any older
# build or release tag of that day. Old builds are never deleted here.
sums=smash-builds.sha256
previous=""
if [ -d smash.app ]; then
    built=smash.app/Contents/MacOS/smash
    if [ -f "$built" ]; then day=$(date -r "$built" +%Y-%m-%d); else day=$(date +%Y-%m-%d); fi
    highest=0
    for used in $( (ls -d smash-"$day"-v*.app 2>/dev/null; git tag -l "$day-v*" 2>/dev/null) | sed -E "s/^(smash-)?$day-v([0-9]+)(\.app)?$/\2/" | grep -E '^[0-9]+$'); do
        [ "$used" -gt "$highest" ] && highest=$used
    done
    previous="smash-$day-v$((highest + 1)).app"
    mv smash.app "$previous"
    [ -f "$previous/Contents/MacOS/smash" ] && shasum -a 256 "$previous/Contents/MacOS/smash" >> "$sums"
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
echo "Checksums of older builds: $sums"
echo "Running smash: shasum -a 256 \"\$(ps -o comm= -p \"\$(pgrep -x smash)\")\""
