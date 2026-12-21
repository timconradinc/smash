# Plan: Window management, version 1

Implements the [approved intent](intent.md). Proposed by the AI and approved
by the human on 2026-12-20, including design choices 6 and 9.

## Design choices

Each was proposed by the AI and approved by the human with this plan.

1. **Hiding windows: park them in a screen corner.** A window on an inactive
   desktop is moved so that only a one-pixel strip stays on screen at the bottom
   corner, as AeroSpace does ([release notes](https://newreleases.io/project/github/nikitabobko/AeroSpace/release/v0.14.0-Beta)).
   This is fast, has no animation and keeps the Dock clean. Minimizing was
   rejected: it animates, fills the Dock, and older reports say it works
   unevenly across applications ([Apple list](https://lists.apple.com/archives/accessibility-dev/2007/Jan/msg00002.html)).
   smash saves each parked window's real place to disk before moving it.
2. **Telling your moves from macOS moves.** A move made while a mouse button
   is held down is yours, and smash learns it. Any other move is put back.
3. **Noticing changes quickly.** smash listens for Accessibility notifications
   (window created, moved, resized, closed, focused) for each application.
   The existing four-second scan remains as a backstop.
4. **Recognizing a nag.** A window is a nag when it is not attached to another
   window and any of these hold: its type is a dialog or floating window; its title
   mentions an update, upgrade or new version; or it is smaller than
   640 × 480 points and its application already has a larger window. The menu offers
   **Not a Nag** to undo a wrong guess for that application.
5. **Not stealing your typing.** If a nag takes focus, smash moves it to Nagging
   and gives focus back to the window you were using.
6. **Following you.** When you switch to an application from the Dock or with
   Command-Tab, smash shows the desktop that holds its window.
7. **Switching desktops.** From the menu, which lists the desktops and marks the
   current one, and with Control-Option-1 to 9. These shortcuts need no extra permission.
8. **Saved state.** Learned positions, rules and parked windows are stored in
   `~/Library/Application Support/smash/` as JSON. Window titles are stored only
   inside rules you create.
9. **Desktop 1 is your starting desktop.** It holds whatever was open when
   smash started and is never removed.

## What changes

- `Sources/Desktops.swift` (new): desktops, assignment by rule, application or nag, and removal when empty. No macOS calls, so unit tests can cover all of it.
- `Sources/Mover.swift` (new): reads and sets window positions, parks and unparks, and restores focus.
- `Sources/Watcher.swift` (new): Accessibility notifications, mouse-button check and application activation.
- `Sources/Store.swift` (new): saving and loading state.
- `Sources/Hotkeys.swift` (new): Control-Option-number shortcuts.
- `Sources/RulesWizard.swift` (new): pick a window, choose what to match, choose a desktop.
- `Sources/main.swift`: desktop list, Nagging badge and list, Forget, Not a Nag, Show All Windows, wizard. Removes "Read-only."
- `Sources/WindowInfo.swift`: rename Miscellaneous to Nagging; keep the window details used by the wizard.
- `Tests/main.swift` and `Tests/Live/`: new unit and live tests; `build.sh` runs the unit tests.
- `docs/SPEC.md` and `.ai/STATUS.md`: updated after each part.

## Order of work

Each part ends with evidence and your review before the next starts.

1. **Desktops.** Model and unit tests; park and unpark a test window (live test); menu list, switching, shortcuts; Show All Windows; unpark everything on quit and on the next launch after a crash.
2. **Application desktops and learned positions.** An unruled application gets a desktop named after it; learn your drags; put back other moves; remember positions after the app relaunches; Forget.
3. **Nagging.** Detection, the Nagging desktop, the badge, the menu list, focus return and Not a Nag. Before building, check what the Tailscale update notice actually is.
4. **Rules and wizard.** Matching by application, type or title, the wizard, rules applied before learning.

## Risks

| Risk | How it would be noticed | Recovery |
| --- | --- | --- |
| smash crashes with windows parked. | Windows are missing from view. | On the next launch, unpark every saved parked window. Show All Windows in the menu. Deleting the state folder and dragging the window back by its one-pixel strip still works. |
| An application refuses to be moved or resized. | The position after a move differs from the request. | Leave it where it is and list it under "Can't manage." |
| smash and an application fight over a position. | Repeated moves of the same window. | Stop after three put-backs within ten seconds and leave that window alone until you move it. |
| Nag detection guesses wrong. | Ordinary windows land on Nagging, or nags stay put. | Not a Nag, a rule, and the live list for tuning. |
| Full-screen windows and windows on another monitor. | They behave oddly when parked. | Leave them alone in version 1. |
| Notifications are missed. | A change is noticed only at the next scan. | The four-second scan backstop. Measured in the live tests. |

## Proof

| Check | How it will be shown |
| --- | --- |
| 1. Unruled application gets its own desktop | Unit test of assignment; live test opens a sample app window and finds it on a new desktop named after it; you confirm with a real app. |
| 2. Empty desktop disappears | Unit test; live test closes the sample and checks the desktop list. |
| 3. Position remembered after relaunch | Live test: move the sample with a simulated drag, quit, reopen and compare frames; you confirm with a real app. |
| 4. Put back within about a second | Live test moves the sample without a mouse press and times the put-back. Ten runs, all under one second. |
| 5. Nags reach Nagging with a badge | Live test opens a small floating window titled "Update available": it lands on Nagging, the badge appears, and it opens from the menu in two clicks. You confirm with a real nag such as Tailscale's, if it is a window. |
| 6. Wizard rule routes windows | Unit tests for each kind of match; you create "Firefox → Web" in the wizard and open a new Firefox window. |
| 7. Quitting shows every window | Live test parks the sample, quits smash and checks the sample is fully on screen; also tested after a forced kill and relaunch. |
