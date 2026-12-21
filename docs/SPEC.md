# smash · Window management specification

This describes intended behavior. No application behavior has been verified.
See [project intent](../INTENT.md), [workflow](../STEPS.md) and [verified work](../.ai/STATUS.md).

> MacOS randomly moving things arbitrarily really annoys me. I want something like twm - https://en.wikibooks.org/wiki/Guide_to_X11/Window_Managers/twm with rules for types of windows or whatever is in the title bar. it should expand desktops and remove unused ones.

## Placement

On startup, organize existing windows without requiring any rules. Group
ordinary windows by application. A newly encountered application gets its
own workspace. Later windows join that workspace unless a rule redirects them.
Remove empty dynamic workspaces while retaining remembered destinations.

Enforce exclusive assignments even after a manual drag or a system move.
If a screen is Firefox-only, return a misplaced iTerm window to an allowed
destination. Never silently relax an exclusion to satisfy a rule.

Use **General** for unmatched ordinary windows that cannot be grouped.
Collect unexpected independent popups and utilities in **Miscellaneous**
without activating their workspace or taking keyboard focus. Keep attached
dialogs with their parent where possible. Protected alerts and windows that
cannot be controlled need explicit testing.

## Menu bar and settings

- **Identify Window** lets the user pick a window, inspect its application,
  type and title, and create a rule from the properties that distinguish it.
  A title match scoped to Firefox can target one category of pages while
  leaving the other Firefox windows alone.
- **Move and Remember** moves all matching windows and saves their destination
  for later matches, including after relaunch. Respect exclusive assignments.
- Give each workspace its own configurable layout. Provide configurable
  global shortcuts and menu controls that work without shortcuts.
- Let users configure whether intentional launches, Dock selections and
  application switching bring the destination workspace forward. Keep
  background activity separate from intentional navigation.
- Provide graphical settings and a human-readable configuration file for
  the same rules and preferences. Remember layouts across monitor changes
  and restore them when a known configuration returns.

## Acceptance checks for implementation

| ID | Action | Expected observation |
| --- | --- | --- |
| 1 | Start with two terminal windows and a chat window, then open a browser twice. | The terminals share a workspace, chat stays separate and both browser windows share a new workspace. |
| 2 | Drag a terminal onto a browser-only screen with another eligible destination available. | The terminal returns to an allowed destination without changing the restriction. |
| 3 | Open an unmatched ordinary window, then close its last instance. | General appears and disappears when empty. |
| 4 | Trigger an independent utility popup while typing. | Miscellaneous receives it, the active workspace stays visible and typing continues in the original window. |
| 5 | Inspect a browser window and create a title rule. Repeat with application and type matches. | Only matching windows move in each case. |
| 6 | Move a matching group, close it, restart smash and reopen one match. | Existing matches move together and the new match lands at the saved destination. |
| 7 | Change one workspace layout and rebind a shortcut. | The other layout stays unchanged and the new binding works. |
| 8 | Toggle following an intentional app switch and repeat the switch. | The workspace follows only when enabled. |
| 9 | Edit a rule through Settings, then edit its destination in the file. | Each interface reflects the other's saved change. |
| 10 | Disconnect and reconnect a second monitor. | Windows remain accessible and the prior arrangement returns. Physical verification deferred until hardware is available. |

## Decisions still needed

- On a single monitor, should exclusivity apply to the active workspace or
  the entire physical display? A display-wide ban can leave no legal place
  to show General or Miscellaneous. Resolve this before implementing fallback.
- Compare native Spaces and app-managed workspaces. Verify placement timing,
  focus control and which popup types are accessible on one monitor first.
- Decide how overlapping rules resolve after exclusions, which layouts ship,
  and how to handle invalid configuration edits. Swift and TOML are candidates.
