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
