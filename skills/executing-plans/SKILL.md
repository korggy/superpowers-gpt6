---
name: executing-plans
description: Use when selected or when Superpowers is active and implementing a plan inline.
---

# Executing Plans

**[Chat routing](../using-superpowers/SKILL.md)** — Start off. Only when your
human partner selects a **Superpowers skill** via the picker, a recognized
`$skill` mention or a direct request to use it by name, apply relevant
workflows in this chat until stopped.
Honor their latest scope and exceptions. Quotes and questions about skills
don't activate. While off, work normally without offers or announcements.
When active, read the linked guide once.

Execute each task yourself. Use the brief for requirements and the ledger
for progress. Review the complete candidate at the end.

**Core principle:** Follow the approved plan, verify each step with
evidence appropriate to the artifact, and record results for resumption.

**Narration:** Follow the host's progress-update cadence with concise findings.
The ledger carries the detailed record.

Start only when implementation is authorized and required approvals are
settled. A design approval, a plan or a skill selection alone grants no
implementation authority. Honor design-only and plan-only limits before
setup. Inline execution grants no permission to delegate review.

Continue authorized work between tasks. Follow current user instructions
and host permissions. Preserve independent approval gates. Ask for missing
authority or material decisions and pause only dependent work. Record
routine decisions in the ledger as
`Ruling: <decision> — <reason> — <cost if wrong>`.

## When to Use

- You have a plan from superpowers-gpt6:writing-plans and your human partner
  chose inline execution at the handoff.
- If delegation is unavailable, work inline within the assignment.
  Disclose unmet requirements for independent reviews or delegated work.
- Prefer superpowers-gpt6:subagent-driven-development when your human partner
  authorizes delegated implementation and task reviews.

## The Process

```dot
digraph process {
    rankdir=TB;

    subgraph cluster_per_task {
        label="Per Task";
        "task-start: brief + BASE; read the brief" [shape=box];
        "Follow the steps, verify behavior and inspect evidence" [shape=box];
        "Step output matches plan's Expected?" [shape=diamond];
        "Plan wrong? Rule and ledger. Code wrong? systematic-debugging" [shape=box];
        "Commit only when authorized" [shape=box];
        "Completion contract met?" [shape=diamond];
        "Record applicable verification evidence; mark todo complete" [shape=box];
    }

    "Setup: plan + spec, authorized workspace, ledger, pre-flight scan" [shape=box];
    "More tasks remain?" [shape=diamond];
    "Final whole-change review within authority" [shape=box];
    "Re-grade, then: Critical/Important → ONE fix pass, verify each fix appropriately; Minor → ledger" [shape=box];
    "Preserve evidence through handoff" [shape=box];
    "If integration is in scope, use superpowers-gpt6:finishing-a-development-branch" [shape=box style=filled fillcolor=lightgreen];

    "Setup: plan + spec, authorized workspace, ledger, pre-flight scan" -> "task-start: brief + BASE; read the brief";
    "task-start: brief + BASE; read the brief" -> "Follow the steps, verify behavior and inspect evidence";
    "Follow the steps, verify behavior and inspect evidence" -> "Step output matches plan's Expected?";
    "Step output matches plan's Expected?" -> "Plan wrong? Rule and ledger. Code wrong? systematic-debugging" [label="no"];
    "Plan wrong? Rule and ledger. Code wrong? systematic-debugging" -> "Follow the steps, verify behavior and inspect evidence";
    "Step output matches plan's Expected?" -> "Commit only when authorized" [label="yes, last step"];
    "Commit only when authorized" -> "Completion contract met?";
    "Completion contract met?" -> "Follow the steps, verify behavior and inspect evidence" [label="no - finish the task"];
    "Completion contract met?" -> "Record applicable verification evidence; mark todo complete" [label="yes"];
    "Record applicable verification evidence; mark todo complete" -> "More tasks remain?";
    "More tasks remain?" -> "task-start: brief + BASE; read the brief" [label="yes"];
    "More tasks remain?" -> "Final whole-change review within authority" [label="no"];
    "Final whole-change review within authority" -> "Re-grade, then: Critical/Important → ONE fix pass, verify each fix appropriately; Minor → ledger";
    "Re-grade, then: Critical/Important → ONE fix pass, verify each fix appropriately; Minor → ledger" -> "Preserve evidence through handoff";
    "Preserve evidence through handoff" -> "If integration is in scope, use superpowers-gpt6:finishing-a-development-branch";
}
```

## Setup

Read the plan, its Global Constraints and the named spec. Before edits,
follow [the branch guard](../subagent-driven-development/references/branch-guard.md).
Use the authorized checkout and prefer native tools for authorized isolation.
Stage, commit, publish or clean up only within current authority.

On Windows, default to PowerShell 7+ for all
[plan helpers](../subagent-driven-development/references/plan-helpers.md).
Use the corresponding `.ps1` scripts for the Bash examples below.
Resolve absolute paths from this installation. Run helpers from the task
checkout. Serialize workspace and ledger writes for this plan.

Conversation context may be lost during compaction. An inline executor that
loses its place re-implements tasks whose commits already exist — the same
failure as a controller re-dispatching them, paid for in your own context.
Track progress in a ledger file, not only in todos. Harness todos are a
live view; the ledger is the record.

The workspace and ledger are shared with superpowers-gpt6:subagent-driven-development
— same directory, same format — so a plan can change executors mid-flight
and the new one resumes from the same ledger.

- Each plan owns a workspace: at skill start, run
  `bash ../subagent-driven-development/scripts/sdd-workspace PLAN_FILE` by its
  absolute path, from the working tree you're executing in. It
  prints the plan's git-ignored directory
  (`<repo-root>/.superpowers/sdd/<plan-basename>/`), home to every
  artifact for THIS plan: ledger, briefs, review packages. Another plan's
  directory is never yours to read or write.
- Check for this plan's ledger at `<workspace>/progress.md`. If its first
  line identifies another plan, leave it alone. For this plan,
  reconcile completion lines with saved evidence and current files
  before resuming at the first incomplete task.
- Create the ledger with its identity as the first line:
  `# SDD ledger — plan: <plan file path>`.
- Preserve the workspace. Git history cannot recover ignored evidence,
  rulings, deferred minors or uncommitted work. On resume check the ledger
  against the actual files, saved snapshots and history.

Create a todo per task. The spec is the
authority the plan argues from, and conflicts inside the plan resolve
against it. A plan with no reachable spec gets a ledger note saying so —
rulings made without one are provisional.

Use superpowers-gpt6:test-driven-development for behavior changes within the
accepted TDD scope. Static artifacts need inspection or validation;
behavior-shaping skills need writing-skills evaluations.

Before Task 1, scan the plan for conflicts between tasks. The plan's
Interfaces blocks tell you where to look: for every task that consumes
what an earlier task produces, one ledger row — the two tasks, what one
produces against what the other consumes, and what you found. Tasks that
share nothing get no row; a plan whose tasks share nothing gets the single
line `Pre-flight: no shared interfaces`. Rule on each conflict a row
surfaces with the spec as the binding authority, record the ruling beside
its row, and start Task 1. Each task's own text is checked when you read
its brief, not here.

## The Task Loop

Everything you print, and every tool result, stays resident in your
context for the rest of the session. Redirect long test output to a file
in the workspace and read its tail; read a brief, not the whole plan.

### 1. Take the task

- Run this skill's `bash scripts/task-start PLAN_FILE N` by its absolute path,
  from the working tree you're executing in. It prints the brief
  path and BASE (the commit the task's range is cut from) in one call.
  Read the brief for every task, including ones you remember from setup:
  what you remember is a summary, the brief has the exact values,
  signatures, and test cases.
- Mark the task's todo in_progress.

Record BASE and pre-existing changes before editing. Keep this state
separate from the plan base for the final review.

### 2. Work the steps

Follow the accepted plan. For behavioral regressions under TDD, observe
the expected failure before the fix, then the passing result. For other
artifacts, use appropriate inspection, validation, or behavior evaluation.

Compare each `Expected:` line with actual results. Run missing or
invalidated checks. Reuse inspected results for unchanged inputs.

- **Matches.** Next step.
- **The code is wrong.** Use superpowers-gpt6:systematic-debugging. Find the
  cause; never patch the symptom to make the step's output match.
- **The plan is wrong** — a step contradicts the spec, an interface from an
  earlier task doesn't match what this task consumes, a command that
  cannot work. Rule on the smallest change that satisfies the spec, ledger
  it as `Task <N>: Ruling: <finding> — <what you decided and why>`, and
  continue. The ruling is carried, not remembered: later tasks that touch
  the same interface read it from the ledger.

Stage or commit only when authorized. A task that spans several commits
is fine; BASE is what the review range is cut from, never `HEAD~1`.

### 3. The completion contract

Before accepting a task's completion line, all of the following are true, with inspected
evidence for the current code, inputs, and environment:

- Every test the brief requires exists and has applicable passing results,
  and you read the output. Record a ruling for a required check that cannot
  run; do not claim that requirement is verified.
- The affected tests and required checks passed after the last relevant
  change. Reuse recorded evidence when nothing has invalidated it.
- Every `Expected:` line in the brief was compared against real output.
- Every deviation from the brief has a `Ruling:` line in the ledger.

**REQUIRED SUB-SKILL:** superpowers-gpt6:verification-before-completion governs
the claim. If any item is missing, the task is not complete: finish it.

### 4. Complete the task

Use the [plan helpers](../subagent-driven-development/references/plan-helpers.md)
when all other requirements are satisfied. Record actual checks as follows.

- **Existing verification log.** Inspect provenance, command, output, exit
  code and covered files, inputs and environment. For applicable passing
  evidence at the same HEAD use
  `bash scripts/task-done PLAN_FILE N BASE --evidence LOG_FILE VERIFIED_HEAD EXIT_CODE COMMAND_LABEL`
  by its absolute path, from the task checkout. Identical HEAD alone
  cannot establish coverage of uncommitted work.
- **Missing or invalidated final check.** Run
  `bash scripts/task-done PLAN_FILE N BASE -- TEST_COMMAND ARG...`
  by its absolute path from the task checkout. In PowerShell use
  `& "$ep/task-done.ps1" $plan $n $base '--' $command @arguments` with the
  absolute installed scripts directory in `$ep`. Inspect the full log.
- **Applicable evidence without a matching helper input**, such as static
  inspection. Record it directly with method, results and scope. Never
  manufacture a passing command or repeat a valid check for bookkeeping.

For direct recording, use `Task <N>: complete (<snapshot>, <verification>, <evidence paths>)`.
The helper records a passing result with exit status, summary and log path.
Record remaining evidence and the actual snapshot for uncommitted work.
Inspect the completion line and evidence before marking the todo complete.
A failed command records no completion. If output, scope or files invalidate
a recorded pass, correct the ledger and investigate.

## Final Review

After the last task, read [references/final-review.md](references/final-review.md)
and perform the required whole-change review. It covers uncommitted evidence,
reviewer contracts, severity, verification by artifact type, and fix scope.

## Finish

Before you delete anything, collect every ledger line containing
`Ruling:` into your final message under "Rulings I made", in the order you
made them, each with what it costs if wrong, and every `minor (deferred)`
line under "Deferred minors". Both lists are exhaustive. Your final
message is the only place the decisions you took on your human partner's
behalf — and the findings you chose not to act on — reach them.

Preserve the ledger, findings, and evidence until the handoff is complete.
Clean up only task-owned scratch when authorized and safely recoverable.
A Git commit does not preserve ignored or untracked evidence. Worktree
cleanup belongs to the native lifecycle in finishing-a-development-branch.

If integration is in scope, use superpowers-gpt6:finishing-a-development-branch.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I remember what Task N says" | You remember a summary. The brief has the exact values. Read it. |
| "The plan's code is right, skip watching the test fail" | A test you never saw fail proves nothing. It is one step. Run it. |
| "I'll run the full suite at the end instead of per step" | Per-step runs are how you learn which step broke it. At completion, inspect evidence for the final state; run missing or invalidated checks and reuse applicable results. |
| "The plan is wrong here, I'll just do the right thing" | Do the right thing and ledger the ruling. Unledgered deviation is a decision made in secret. |
| "I'll write the ledger lines after a few tasks" | Compaction does not wait for a convenient moment. Record each task when complete. |
| "Let me check in before the next task" | Continue authorized work; ask for missing decisions or authority only. Preserve accepted approval checkpoints. |
| "I read my own diff carefully; the final reviewer is redundant" | Same author, same blind spots. Perform the final review within approved scope. |
| "Tests should pass, the change was trivial" | "Should" is not evidence. The contract requires the command and its output. |
| "Subagents are slow and expensive, I'll skip the final review too" | Inline already removed the per-task reviewers. One review of the whole branch is the floor, not the ceiling. |
| "The reviewer said Minor, so it's Minor" | The label graded the spec's silence. Grade what the person gets. Re-grade, then gate. |
| "The fix is obvious, no need to verify it" | Behavior regressions need RED→GREEN evidence; static artifacts need appropriate inspection or validation; instruction changes need behavior evaluation. A diff alone is not verification. |
| "I'll fix the minors too while I'm in there" | Every minor you fix adds a change and verification your partner did not ask for. Ledger them; your partner decides. |
