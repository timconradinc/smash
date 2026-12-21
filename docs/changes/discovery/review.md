# Discovery self-review

Reviewed by the implementing assistant. No known blocking defects in tested paths.

1. Passed build, signature and authorized launch checks. Simulated denied access
   rendered guidance. Actual denial and opening Settings were not exercised.
2. Live sample appeared and disappeared across scans. Short-lived windows
   and specific third-party apps remain unverified.
3. Fixture menu and five grouping tests passed. Sample frame stayed unchanged.
   Manual inspection of the details dialog remains unverified.

## Run from the smash directory

    bash build.sh
    open ./smash.app

Select smash in the menu bar. If needed, use Open Accessibility Settings,
add smash.app and enable it. Reopen the menu after a scan. Identify Window
lists applications and windows. Select a window for details. Preview Organization
groups the same list by suggested destination. Quit smash stops polling.
Remove access in System Settings at any time. The local build is ad hoc signed.

## Reproduce the desktop checks

    smash.app/Contents/MacOS/smash --smoke
    swiftc -module-cache-path .build/cache Sources/WindowInfo.swift Sources/Discovery.swift Tests/Live/main.swift -o .build/live
    .build/live

The live test requires Accessibility access and closes its own sample window.
