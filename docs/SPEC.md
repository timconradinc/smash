# smash · Window management specification

This describes intended behavior. No window management has been built or verified.
Version 1 scope and decisions: [window management intent](changes/window-management/intent.md).
See [project intent](../INTENT.md), [workflow](../STEPS.md) and [verified work](../.ai/STATUS.md).

> MacOS randomly moving things arbitrarily really annoys me. I want something like twm - https://en.wikibooks.org/wiki/Guide_to_X11/Window_Managers/twm with rules for types of windows or whatever is in the title bar. it should expand desktops and remove unused ones.

## Placement

smash manages its own desktops through the public Accessibility interface;
Mission Control does not see them. Windows float where the user or a rule
puts them, and smash restores remembered positions when windows move.

On startup, organize existing windows without requiring any rules. Group
ordinary windows by application. A newly encountered application gets its
own workspace. Later windows join that workspace unless a rule redirects them.
Remove empty dynamic workspaces while retaining remembered destinations.

Enforce exclusive assignments even after a manual drag or a system move.
If a screen is Firefox-only, return a misplaced iTerm window to an allowed
destination. Never silently relax an exclusion to satisfy a rule.

Use **General** for ordinary windows that have no application name.
Collect small nagging popups, such as update notices, in **Nagging**
without activating their workspace or taking keyboard focus. The menu bar
icon shows a badge while Nagging holds windows, and the menu lists each one.
Keep attached dialogs with their parent where possible. Protected alerts and windows that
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
| 3 | Open an ordinary window from an application with no rule, then close its last instance. | A desktop named after the application appears and disappears when empty. |
| 4 | Trigger an independent utility popup while typing. | Nagging receives it, the active workspace stays visible and typing continues in the original window. |
| 5 | Inspect a browser window and create a title rule. Repeat with application and type matches. | Only matching windows move in each case. |
| 6 | Move a matching group, close it, restart smash and reopen one match. | Existing matches move together and the new match lands at the saved destination. |
| 7 | Change one workspace layout and rebind a shortcut. | The other layout stays unchanged and the new binding works. |
| 8 | Toggle following an intentional app switch and repeat the switch. | The workspace follows only when enabled. |
| 9 | Edit a rule through Settings, then edit its destination in the file. | Each interface reflects the other's saved change. |
| 10 | Disconnect and reconnect a second monitor. | Windows remain accessible and the prior arrangement returns. Physical verification deferred until hardware is available. |

## Decisions still needed

- On a single monitor, should exclusivity apply to the active workspace or
  the entire physical display? A display-wide ban can leave no legal place
  to show General or Nagging. Resolve this before implementing fallback.
- Resolved 2026-12-20: app-managed workspaces, not native Spaces. Still verify
  placement timing, focus control and which popup types are accessible.
- Decide how overlapping rules resolve after exclusions, which layouts ship,
  and how to handle invalid configuration edits. Swift and TOML are candidates.
