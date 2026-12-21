# Intent: List of things to improve

## AI-IGNORE

> **How to use this file:** This is your running list. While the AI works, jot down anything you notice or want to remember, in a few words, under NEW. For example: `- Check the mobile layout after the menu change`. Writing it down does not start work; tell the AI when to pick an item up. You can watch items move to ACTIVE and DONE as the work happens.

## Task rules

Only the human adds items. Adding an item to NEW does not authorize work on it. Move an item to DONE only after verification and the [step-by-step review](AGENTS.md#step-by-step-review) pass. Include evidence and a link to the change.

Every new item includes [brainstorming](AGENTS.md#brainstorming) by default. Keep it in NEW during discussion. Move it to ACTIVE when the human approves the plan and implementation begins.

## NEW

## ACTIVE

## DONE

- **2026-12-20 · Review, publish and plan window management** (one chat session)
  1. Reviewed the project: tests pass; the app only reads windows. [Review notes](.ai/STATUS.md)
  2. Published: `git init -b main && git add . && git commit -m "Start project" && gh repo create smash --public --source=. --remote=origin --push` → [timconradinc/smash](https://github.com/timconradinc/smash)
  3. Pinned builds to Apple silicon, macOS 14+ (`-target arm64-apple-macos14` in `build.sh`, `LSMinimumSystemVersion` in `Info.plist`, ce40617).
  4. Released: `bash build.sh && ditto -c -k --norsrc --noextattr --noqtn --keepParent smash.app smash-DATE-vN.zip && gh release create DATE-vN smash-DATE-vN.zip --prerelease` → [2026-12-20-v2](https://github.com/timconradinc/smash/releases/tag/2026-12-20-v2). v1 needs macOS 27.2; its notes say so.
  5. Ran it: menu bar works, no window management yet.
  6. Agreed the plan: own desktops (no Spaces, no SIP), floating windows, rules first then learned positions, one desktop per unrecognized app, a Nagging desktop with a menu bar badge, a rules wizard. [Brief](docs/changes/window-management/intent.md)
