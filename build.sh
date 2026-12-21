#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build/cache
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/WindowInfo.swift Sources/Desktops.swift Sources/Store.swift Tests/main.swift -o .build/tests
.build/tests
bundle=smash.app/Contents
mkdir -p "$bundle/MacOS"
swiftc -target arm64-apple-macos14 -module-cache-path .build/cache Sources/*.swift -o .build/smash
cp Info.plist "$bundle/"
cp .build/smash "$bundle/MacOS/"
codesign --force --sign - smash.app
codesign --verify --strict smash.app
"$bundle/MacOS/smash" --test-menu
