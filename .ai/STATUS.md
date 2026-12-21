# Project status

## Project context

These notes came from the project setup. Verify claims before reporting them as completed work.

## Verified work

### 2026-12-20 — Specification and workflow

Added the [proposed behavior and ten acceptance checks](../docs/SPEC.md)
and [adapted workflow](../STEPS.md) with three change templates.
Self-review with Python verified the intent quote, check numbering and local
links. Compared template text with [upstream](https://github.com/timconradinc/ai-scaffold/tree/main/docs/changes/_template).
Before and after shasum values matched for INTENT.md, AGENTS.md, README.md
and TODO.md. No app built or tested. Single-display exclusivity and workspace
implementation remain open. Physical multi-monitor testing is deferred.

### 2026-12-20 — Read-only discovery prototype

Built [smash](../Sources/main.swift) and recorded [checks and limitations](../docs/changes/discovery/review.md).
The initial placement test could not compile before WindowInfo existed.
bash build.sh passed five placement checks, signing and menu tests.
The --smoke launch reported authorized access. The live test detected its
sample, preserved its frame and verified removal. No workspace actions implemented.

Seen once — AppKit aborted during sandboxed menu testing. The same binary
passed in the desktop session. Exact sandbox restriction unknown.

### Phase 1 — Offscreen discovery and status icon

[Discovery](../Sources/Discovery.swift) now separates possible offscreen records
from inspectable windows. [Menu](../Sources/main.swift) uses labeled status symbols.
Self-review — bash build.sh passed placement, filtering, symbol, menu and signing
checks. New tests initially lacked WindowIndex and ScanStatus. A PID conversion
failure was corrected by bridging numeric values through NSNumber.
The authorized test scan found three inspectable terminals, one chat window
and two possible browser records. Candidates may include helpers or miss small
windows. Matching by bounds can conflate equal frames on separate desktops.
The relaunched menu requested Accessibility access again. Live menu counts
after authorization remain unchecked.

Seen once — the sample was missing in one scan started before app.run().
The exact trigger was not proven. The [live test](../Tests/Live/main.swift)
now begins after AppKit launch. Three consecutive .build/live runs passed
detection, unchanged frame and removal. No window management implemented.

### Accessibility setup, grouping preview and persistent menu icon

Added [setup guidance](../Sources/AccessGuide.swift), [grouping and reopen handling](../Sources/main.swift)
and [tiled status artwork](../Sources/WindowInfo.swift). Setup follows
[Apple’s instructions](https://support.apple.com/guide/mac-help/allow-accessibility-apps-to-access-your-mac-mh43185/mac).
Self-review — new menu checks failed before implementation. bash build.sh
and --smoke passed, including five distinct icon renders and three grouping
menus. Reviewed rendered artwork. Live app exposed one menu item. Verified
three setup button descriptions in Accessibility. Did not change permissions,
test the user approval transition or verify visibility under menu bar auto-hide.
Grouping is read-only. Seen once — lock imagery obscured the app identity
during setup. Replaced it with a consistent tiled silhouette.

### 2026-12-20 — Version control, public repository and release 2026-12-20-v1

At the human's request, made smash its own Git repository, committed all
25 project files as "Start project" (f85d2e0) and published them publicly at
[timconradinc/smash](https://github.com/timconradinc/smash). Before publishing,
searched the files for secrets, local paths and email addresses and found none.
`.build/` and `smash.app/` stay excluded. GitHub listed 25 files on `main`.

Built [release 2026-12-20-v1](https://github.com/timconradinc/smash/releases/tag/2026-12-20-v1)
with bash build.sh on macOS 27.2.1 with Swift 6.4.2: placement, offscreen,
symbol, grouping and menu checks passed. The app is arm64 only and ad hoc signed,
not notarized. The zip leaves out extended attributes, and its signature verified
after extraction. The release is the same read-only discovery prototype:
no window management. Launch, the live test and the permission flow were not run.

Open issues from the 2026-12-20 review: the menu stays stale after a scan
finishes, the details dialog may open behind other windows, no minimum macOS
version is declared, and rebuilds probably reset Accessibility access because
of ad hoc signing (not verified). The native Spaces feasibility question is not researched.

### 2026-12-20 — Pin Apple silicon and macOS 14 in builds

[build.sh](../build.sh) now passes `-target arm64-apple-macos14` to both
compiles and [Info.plist](../Info.plist) declares LSMinimumSystemVersion 14.0.
Self-review: bash build.sh passed all checks, plutil lint passed and the signature
verified. vtool showed minos 27.2 before the change and 14.0 after, with arm64 only.
Running on macOS 14 itself is not tested. Open issue: the published
2026-12-20-v1 zip still requires macOS 27.2, but its notes say macOS 14.

### 2026-12-20 — Release 2026-12-20-v2 and v1 notes correction

Published [release 2026-12-20-v2](https://github.com/timconradinc/smash/releases/tag/2026-12-20-v2)
built from ce40617: arm64 only, minos 14.0, signature verified after unzip,
same features as v1. Corrected the [v1 notes](https://github.com/timconradinc/smash/releases/tag/2026-12-20-v1)
to say v1 requires macOS 27.2 and to point to v2. Intel Macs are not supported.
macOS 14 through 27.1 remain untested; the human has no way to test them.
Seen once — the first release went out with a minimum macOS version
nobody chose, because build.sh did not pin a target. Its notes stated an unverified requirement.

### 2026-12-20 — Window management brief approved (STEPS step 2)

Saved the approved brief as [window management intent](../docs/changes/window-management/intent.md)
with seven success checks and nine decisions. Updated [SPEC.md](../docs/SPEC.md):
app-managed floating desktops, Nagging replaces Miscellaneous, unruled
applications get their own desktop, and the native Spaces question is resolved.
Self-review: every brief decision appears once; link targets exist.
No code changed. The discovery code still says Miscellaneous; that is left
for the build step. No TODO.md item exists for this work because only the human adds them.

### 2026-12-20 — Window management build step 1: desktops

Plan approved by the human. Added [desktop model](../Sources/Desktops.swift),
[window mover](../Sources/Mover.swift), [desktop manager](../Sources/Manager.swift),
[crash-recovery store](../Sources/Store.swift) and [shortcuts](../Sources/Hotkeys.swift).
The menu lists desktops (Control-Option-1 to 9), Move Front Window To,
and Show All Windows. Switching to an app whose window is on another desktop
shows that desktop. Quitting (menu, SIGTERM, SIGINT, SIGHUP) puts every
window back; the next launch recovers windows left in the corner after a crash.
Only standard windows of regular applications are managed.

Self-review: new unit and menu tests failed before the code and pass after.
bash build.sh passed. Live tests with separate helper processes passed three runs
each: [parking](../Tests/Live/main.swift) (a 1 × 32 pt strip remains because macOS
keeps title bars on screen; under 1 ms) and [desktops](../Tests/LiveDesktops/main.swift)
(switch about 5 ms, rescan, brought-back window, move, quit restore).
Not yet checked by the human in real use. Not tested: Control-Option shortcuts
and Dock/Command-Tab following in the real app, a real forced kill of smash.app,
multiple monitors.

Seen once — the first desktop live test adopted every window, including the
human's three iTerm windows and three Notification Center widgets, and parked
them; a failed check then exited without restoring them. All six were put back
from the saved positions (two identical widgets may have swapped). Causes: no
filter for system or non-standard windows, a live test that used real windows,
and a failure path without cleanup. Fixed with a managed-window filter and test,
a test limited to its own windows, and restore on failure.
Seen once — an in-process Accessibility move from a background thread crashed
AppKit; live tests now drive a separate helper process.
Also fixed in review: crash-recovery records no longer store window titles.

### 2026-12-20 — Review fixes for desktops (build step 1)

The human asked for a review of the desktops commit and approved fixing its two
must-fix findings. Both could leave a window hidden in the parking corner with
no way back through Show All or Quit.

- A scan that could not read an application in time (busy, launching) treated
  its windows as closed and erased their saved positions. Windows of unreadable
  applications are now kept ([closedWindows](../Sources/Desktops.swift),
  [discovery](../Sources/Discovery.swift), [reconcile](../Sources/Manager.swift)).
- Moving a window to a desktop that had since been removed parked it while the
  model still listed it as on screen. `DesktopSet.add` now reports an unknown
  desktop and `move` stops. Show All now puts back every window with a saved
  position, not only those the model lists as hidden.

Verification: each new check failed before its fix and passes after. Unit test
for unreadable applications failed at Tests/main.swift:78 against the old rule;
the [live desktop test](../Tests/LiveDesktops/main.swift) failed at "move to a
missing desktop" (window parked) and, with only that fix, at "show all" (window
left parked). After both fixes: bash build.sh passed; both live tests passed.
Probe of 10 running applications: apps with no windows return an empty list,
not an error, so closed windows are not kept by mistake.

Open (minor review findings, not fixed): minimized and full-screen windows
move to whichever desktop is viewed; `move` does not advance the scan
generation, so a narrowly timed stale scan can still mislabel a window.
Not tested: a really hung application; multiple monitors.

Seen once — the live test's failure path does not delete its temporary store
file; two deliberate failing runs left two files in the temp folder, removed by hand.

### 2026-12-20 — Minor review fixes for desktops

The human approved fixing the two minor review findings and evaluating what
was not checked.

- Minimized windows lost their desktop. Cause (the review guessed wrong): macOS
  reports a minimized window with subrole AXDialog, so it stopped counting as
  managed and the next scan treated it as closed. A known window now stays on
  its desktop while it is listed, and minimized or full-screen windows never
  count as brought back ([broughtBack](../Sources/Desktops.swift),
  [discovery](../Sources/Discovery.swift), [reconcile](../Sources/Manager.swift)).
- `move` now advances the scan generation, so a scan taken before a move
  cannot undo it.

Verification: new [live checks](../Tests/LiveDesktops/main.swift) failed before
each fix ("minimized A moved to desktop none"; "stale scan undid the move of A")
and pass after; five new unit checks for `broughtBack` pass. bash build.sh and
both live tests passed. Probes with throwaway test windows: a frozen (SIGSTOP)
application was marked unreadable and its window kept (scan 1.82 s against a
normal 1.6 s); a full-screen window reports AXStandardWindow, kept its desktop
and stayed full screen while another desktop was shown.

Not tested: minimized windows of real applications (none were open; only the
test window was seen reporting AXDialog); full screen against the old code;
multiple monitors (one display, and the human has no way to simulate more).
Observed, not fixed: a scan takes about 1.6 s on the same queue as moves, so
a desktop switch can wait up to that long behind a scan.

Seen twice, same cause — the live test's failure path does not delete its
temporary store file (left files after deliberate failing runs, removed by hand).
Proposed to the human: `fail()` also deletes the store file. Approved and done
in [the desktop live test](../Tests/LiveDesktops/main.swift): with a forced
failure, the old version left one temp file and the new version left none.
Seen once — the review named the wrong cause for the minimized-window finding;
a live check found the real one before the fix.

### 2026-12-20 — Faster scans: shorter timeout for background applications

Cause, measured read-only: of a ≈1.6 s scan, 1.52 s went to six web page
helper processes (Safari and Mail) that never answer Accessibility and time
out at 0.25 s on every scan. Desktop switches wait behind a running scan.
The human chose option A: background (non-regular) applications now get a
0.05 s timeout; regular applications, the only ones smash moves, keep 0.25 s
([scanTimeout](../Sources/WindowInfo.swift), [discovery](../Sources/Discovery.swift)).

Verification: scan time, second and later scans in a process, three each,
old build against new build run side by side: before 1.55 / 1.57 / 1.55 s and
1.29 / 1.29 / 1.29 s; after 0.31 / 0.29 / 0.33 s and 0.30 / 0.30 / 0.28 s.
Windows listed unchanged: 14, of which 3 managed and 10 from background
applications (the same MenuBarAgent and Notification Center windows).
New unit check failed before (no `scanTimeout`) and passes; bash build.sh and
both live tests passed. Not measured: the time a real desktop switch waits.
Risk: a slow background application is reported unreadable in the menu more often.

### 2026-12-20 — Builds keep the previous version, with checksums

Human's rule: each new build is smash.app; an older build is renamed
smash-yyyy-mm-dd-vN.app. [build.sh](../build.sh) now renames the previous
smash.app after the tests pass, using the day its executable was built and one
more than any older build or release tag of that day (today's next is v3,
after release tags v1 and v2). It appends the old executable's SHA-256 to
smash-builds.sha256, prints the previous and new checksums and a command for
the running smash's checksum, and touches smash.app so Finder shows the build
time. Old builds and the checksum file are git-ignored; none are deleted.

Verification on a copy with tags 2026-12-20-v1 and v2: three builds left
smash.app, smash-2026-12-20-v3.app and smash-2026-12-20-v4.app;
`shasum -a 256 -c smash-builds.sha256` reported OK for both; git ignored all
four. A compiled stand-in kept running after its bundle was renamed, so a
running smash is no longer overwritten in place. Builds of the same source
have identical checksums (ad hoc signing is repeatable): a checksum identifies
the code, not the build run. Not done: a build in the real project folder.
Open: a future release tag could reuse a number already given to an old local build.

### 2026-12-20 — Archive naming: archive/smash-YYYY-MM-DD-VV-local.app

Human's rule, to avoid clashing with release tags: old builds are named
YYYY-MM-DD-VV-source, with source "local" for build.sh builds, and only
smash.app is left in the project folder. [build.sh](../build.sh) now moves the
previous smash.app to archive/smash-YYYY-MM-DD-VV-local.app (two-digit number,
next for that day) and records checksums in archive/SHA256SUMS; archive/ is
git-ignored. Also replaced two `[ … ] && …` lines with `if`, which cannot stop
the script under `set -e`.

Verification on a copy: three builds left smash.app alone in the folder with
archives 01 and 02, both OK under `shasum -a 256 -c archive/SHA256SUMS`; with
archives 07 and 09 present the next two were 10 and 11; an executable dated
2026-12-18 was archived as smash-2026-12-18-01-local.app. Supersedes the
smash-DATE-vN.app naming above; no archives of that kind existed in the real folder.
