# Intent: Let one AI edit at a time across linked Git worktrees

## AI-IGNORE

> **How to use this file:** You need this only when several AI sessions work on the same code repository at the same time. Paste the quoted instruction below into each AI, and they will take turns. You never run the commands yourself, except to clear a lock left behind by a crashed session (see "Stale locks" at the end).

## Give this instruction to each AI

> Read .ai/AI-LOCK.md before editing. Acquire the shared lock before changing files, building or committing. If another session holds it, stay read-only and retry later. Release only your own lock when finished. Never clear another session's lock.

## What the lock is

The lock is a directory named `agent-lock` inside the repository's shared Git directory, which you can find with `git rev-parse --git-common-dir`. Every linked worktree shares that directory and Git never commits it, so all sessions see the same lock and it never reaches a commit. The `owner` file inside it records who holds the lock, the branch, the worktree, the task, the start time, and a random session ID.

`mkdir` is the test-and-set step. It either creates the directory or fails because the directory already exists, so two sessions cannot both acquire the lock. A plain file check followed by a write would leave a window in which both sessions could win.

The lock is advisory. It works only when every agent follows this rule in the same local repository. It does not cover separate clones, other computers, humans editing by hand, or agents that ignore it. Reading, searching and planning need no lock.

## Check

```sh
cat "$(git rev-parse --path-format=absolute --git-common-dir)/agent-lock/owner"
```

If there is no such file, no session holds the lock. If the directory exists but has no owner file, another session may be partway through acquiring it, so treat the lock as held.

## Acquire

Run this from your worktree root. Replace the agent name and the task with your own name and the exact approved TODO.md item. Keep `$lock` and `$session` for the release step.

```sh
common=$(git rev-parse --path-format=absolute --git-common-dir) &&
lock="$common/agent-lock" &&
session=$(uuidgen) &&
mkdir "$lock" &&
printf 'agent: %s\nbranch: %s\nworktree: %s\ntask: %s\nsince: %s\nsession: %s\n' \
  "AGENT_NAME" "$(git branch --show-current)" "$PWD" "TODO item" \
  "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$session" > "$lock/owner" &&
printf 'Acquired by session %s\n' "$session"
```

Continue only if it prints `Acquired`. If `mkdir` fails, another session holds the lock: stay read-only and retry later.

While you hold the lock, move the task from NEW to ACTIVE. After verification and the [step-by-step review](../AGENTS.md#step-by-step-review) pass, move it to DONE with a link to the change. Leave unfinished work in ACTIVE.

## Release

Use the same shell, or set `lock` and `session` again to the values from your acquisition step. Never copy a session ID out of the owner file to claim the lock: the release step checks the ID so that only the owner can release it.

```sh
test -n "$lock" && test -n "$session" &&
grep -Fxq "session: $session" "$lock/owner" &&
rm "$lock/owner" && rmdir "$lock"
```

## Stale locks

A lock never expires. A crashed or abandoned session leaves its lock in place, and every other session stays read-only. Only a human may declare a lock abandoned. Read the owner file, confirm that its session is no longer running, then copy that session ID into `stale`. The command removes the lock only if the same session still owns it, so a lock another session took in the meantime survives.

```sh
lock="$(git rev-parse --path-format=absolute --git-common-dir)/agent-lock"
stale="SESSION_ID_FROM_OWNER_FILE"
grep -Fxq "session: $stale" "$lock/owner" && rm "$lock/owner" && rmdir "$lock"
```

If an interrupted acquisition left the directory without an owner file, run `rmdir "$lock"` instead. It fails, safely, if an owner file has appeared since you looked.
