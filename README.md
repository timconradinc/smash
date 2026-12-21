# smash

Only two files need your input. Tell your AI to read this README to get started.

## For any AI

1. Read [INTENT.md](INTENT.md) first. Follow [AGENTS.md](AGENTS.md), including its privacy report. Skip AI-IGNORE sections and their subsections.
2. Check [TODO.md](TODO.md) and relevant project files. Use [.ai/STATUS.md](.ai/STATUS.md) for context. Check reported progress against evidence. Read [.ai/SESSION.md](.ai/SESSION.md) only with permission for this session and tool.
3. Explain the goal, current state, gaps and what to preserve in plain language. Separate facts from assumptions. If a file is unavailable, say so.
4. Recommend one next step. Analysis alone does not authorize changes. Keep approved context in .ai/ and leave the goal and new tasks to the human.

## AI-IGNORE

### What you edit

- [INTENT.md](INTENT.md) — update your goal or add details.
- [TODO.md](TODO.md) — jot down ideas under NEW. Discuss them before starting work.

To start a conversation, give your AI access to the project and paste this request:

> Read README.md and follow “For any AI.” Explain where the project stands and suggest one next step. Wait for my answer before changing anything.

You can leave the other files alone. The .ai folder is part of the project and is shared when you push it.

<details>
<summary>Optional Git setup</summary>

From the parent of the freshly extracted project folder, run in a POSIX shell:

```sh
cd smash &&
git init -b main &&
git add . &&
git commit -m "Start project"
```

### Optional GitHub upload

Review the files first. From the project folder, use the signed-in GitHub CLI to create a private repository and push the commit.

```sh
gh repo create smash --private --source=. --remote=origin --push
```

</details>
