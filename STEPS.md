# smash workflow

Adapted from [ai-scaffold](https://github.com/timconradinc/ai-scaffold/blob/main/STEPS.md).
Follow [AGENTS.md](AGENTS.md) for approvals, privacy and pace. Start with
[INTENT.md](INTENT.md). Stop if a change conflicts with that intent.

For each step, state the outcome, review the evidence, report gaps and wait
for human acceptance before continuing unless the human changes the pace.
A small, clear request can be one step. Only the human adds work to [TODO.md](TODO.md).
Follow the [shared lock instructions](.ai/AI-LOCK.md) before edits.

| Step | Work | Ready for review when |
| --- | --- | --- |
| 1. Set up | Compare the goal with existing work. | The goal, constraints and work to preserve are clear. |
| 2. Plan | Create a named folder under docs/changes and copy the [intent form](docs/changes/_template/intent.md). | Each outcome has an observable pass or fail condition. |
| 3. Design | Compare options and fill the [plan](docs/changes/_template/plan.md). | Every check has a way to prove it, and risks and recovery are covered. |
| 4. Build | Implement approved parts in order. | Each part has evidence or a recorded reason it remains open. |
| 5. Check | Test real use and complete the [review](docs/changes/_template/review.md). | Every check has a result and no required fix remains. |
| 6. Finish | Request acceptance and reconcile the [specification](docs/SPEC.md) and [status](.ai/STATUS.md). | Delivered behavior is distinguishable from planned work. |
| 7. Improve | Record causes of mistakes and suggest prevention for repeats. | Lessons are recorded according to AGENTS.md. |

Start subsequent changes at step 2. Preserve completed forms. If new evidence
invalidates a decision, report it and revisit the affected step. Resolve
conflicts in favor of the approved change intent, then the specification,
then the plan, always subject to the project intent.

For future parallel work, agree on shared interfaces and integration order,
then check the combined result. Wider autonomy requires explicit human approval.
