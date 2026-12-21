# Intent: Window management, version 1

Serves the [project intent](../../../INTENT.md). Approved by the human on 2026-12-20.

## Problem

macOS places windows unpredictably, and nagging popups such as update
notices get lost or get in the way.

## Outcome

A floating window manager that keeps every window where it belongs and sorts
windows onto desktops it creates and removes itself.

## Must stay the same

- smash never closes or quits other applications' windows.
- If smash quits or crashes, every window must still be reachable. Quitting
  shows every hidden window again.
- No private Apple interfaces and no need to disable System Integrity Protection.

## Not in this change

Tiling, multiple monitors, a settings window, an editable rules file, and
testing on Intel Macs or macOS versions before 27.2.

## Success checks

1. Open an application with no rule: a desktop named after it appears and its windows go there.
2. Close that application's last window: its desktop disappears.
3. Drag a window, quit its application and reopen it: the window returns to the same place.
4. When macOS or the application moves a window, smash puts it back within about a second.
5. Trigger an update notice or another small popup: it lands on Nagging, the menu bar icon shows a badge, and the notice can be opened from the menu in two clicks.
6. Create a rule such as "Firefox → Web" in the wizard: new Firefox windows land on Web.
7. Quit smash: every hidden window becomes visible again.

## Decisions

All made by the human on 2026-12-20 unless noted.

1. smash manages its own desktops through the public Accessibility interface. Mission Control does not see them. Native Spaces were rejected because they need private interfaces and, for some actions, disabling System Integrity Protection.
2. Windows float where the user or a rule puts them.
3. Rules decide first. A rule matches by application, window type or title and sends windows to a named desktop. A rules wizard builds a rule from a chosen window.
4. Learning fills in the rest. smash remembers where the user puts each application's windows and restores them if they move. A Forget item resets an application.
5. An unrecognized application gets its own desktop, named after it. (The AI read "their own desktop" as one per application; the human approved the brief that said so.)
6. Small nagging popups such as update notices go to a desktop called Nagging. The menu bar icon shows a badge when it holds windows, and the menu lists each one so it can be opened.
7. Desktops disappear when empty.
8. Attached dialogs such as save sheets stay with their parent window.
9. Build order: desktops; per-application desktops with remembered positions; Nagging with the badge; rules and the wizard. The human reviews each before the next starts.

## Open questions for design

- How to hide windows on inactive desktops: moving them offscreen or minimizing them.
- How to tell a nagging popup from a small ordinary window reliably.
- Whether smash can avoid taking keyboard focus when a nag appears.
- Whether the Tailscale update notice is a window at all. A system notification banner or a menu item cannot be moved.
