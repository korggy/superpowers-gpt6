---
name: using-git-worktrees
description: Use when selected or when Superpowers is active and isolating work or verifying a worktree for implementation.
---

# Using Git Worktrees

**[Chat routing](../using-superpowers/SKILL.md)** — Start off. Only when your
human partner selects a **Superpowers skill** via the picker, a recognized
`$skill` mention or a direct request to use it by name, apply relevant
workflows in this chat until stopped.
Honor their latest scope and exceptions. Quotes and questions about skills
don't activate. While off, work normally without offers or announcements.
When active, read the linked guide once.

## Overview

A request to write a plan grants no permission to create a workspace, branch or commit. Verify the checkout before implementation. Respect any remaining design and execution checkpoints.

Prefer your platform's native worktree tools. Fall back to manual git worktrees only when no native tool is available and isolation is authorized.

**Core principle:** Detect existing isolation first. Then use native tools. Then fall back to git. Never fight the harness.

For inspection alone, stop after Step 0. Do not run setup or create anything.

## Step 0: Detect Existing Isolation

**Before creating anything, inspect existing isolation and the task's worktree preference.** In Codex, inspect available attachment records (`list_artifacts` when exposed) for a suitable active worktree attached to this task. Match its repository, path, and starting state to the authorized work; use its workspace path. Do not assume the current shell moved when a native tool created or attached a checkout.

Inspect Git state in the selected checkout. These read-only commands work in PowerShell and Bash; stop on a failed command rather than interpreting empty output as a valid state:

```text
git rev-parse --show-toplevel
git rev-parse --verify HEAD
git rev-parse --absolute-git-dir
git rev-parse --path-format=absolute --git-common-dir
git branch --show-current
git rev-parse --show-superproject-working-tree
```

Record the intended starting commit as `START_HEAD` (resolve a requested ref first, otherwise use the current HEAD). If HEAD is unborn, report that separately. Never interpret an arbitrary failure as an unborn branch. Bash example for the current checkout:

```bash
GIT_DIR=$(git rev-parse --absolute-git-dir) &&
GIT_COMMON=$(git rev-parse --path-format=absolute --git-common-dir) &&
BRANCH=$(git branch --show-current) &&
START_HEAD=$(git rev-parse --verify HEAD) &&
printf 'GIT_DIR=%s\nGIT_COMMON=%s\nBRANCH=%s\nSTART_HEAD=%s\n' "$GIT_DIR" "$GIT_COMMON" "$BRANCH" "$START_HEAD"
```

**Submodule guard:** Different Git and common directories can also occur inside a submodule. If `--show-superproject-working-tree` returns a path, inspect that context before treating the current checkout as a linked worktree.

**If the absolute Git and common directories differ (and not a submodule):** You are already in a linked worktree. Verify its base and local state, including ignored files. Reuse it when suitable for this task and skip to Step 2. Do not create a second checkout merely because this workflow started.

Report with branch state:
- On a branch: "Already in isolated workspace at `<path>` on branch `<name>`."
- Detached HEAD: "Already in isolated workspace at `<path>` (detached HEAD; no branch checked out)."

Detached HEAD proves only that no branch is checked out. Establish ownership from host/session records, and capabilities from current tools, permissions, and observed results. Create a branch only when the authorized work needs one. Git state does not authorize staging, committing, publishing, or cleanup.

**If no suitable worktree exists:** Use an already-authorized isolation choice without asking again. If an isolation decision is needed and no preference applies, ask once.

> "Would you like me to set up an isolated worktree? It protects your current branch from changes."

If the user declines, work in place and do not repeat the offer. Continue independent authorized work while an optional choice is pending. If isolation is a required checkpoint of the accepted workflow, pause only work that depends on it and explain the applicable requirement.

## Step 1: Create Isolated Workspace

Proceed only with authorization. Check each affected repository separately.

### 1a. Native Worktree Tools (preferred)

With isolation authorized, look for native tools such as `EnterWorktree` or `create_worktree`, including deferred tools. Pass the intended `START_HEAD` if supported. For Codex, follow [native worktree setup](../using-superpowers/references/codex-tools.md#native-worktree-setup): inspect attachments, reuse a suitable existing checkout, or create/attach one and use the returned workspace path. Confirm asynchronous completion before setup.

Native tools manage placement and lifecycle; they may use detached HEAD and may not copy uncommitted changes. Check the current contract and intended starting ref. Record the returned identity and path for later cleanup.

**Verify the base commit before Step 2.** Native creation may start from a remote default missing local commits. In the returned workspace, compare HEAD with the verified `<START_HEAD>` hash. On a fresh, clean task checkout only, with authority to fast-forward and no ignored files at risk, this Bash check brings a behind checkout forward:

```bash
if [ "$(git rev-parse HEAD)" != "<START_HEAD>" ]; then
    if git merge-base --is-ancestor HEAD "<START_HEAD>"; then
        git merge --ff-only "<START_HEAD>"
    elif ! git merge-base --is-ancestor "<START_HEAD>" HEAD; then
        echo "DIVERGED: worktree=$(git rev-parse --short HEAD) start=<START_HEAD>"
    fi
fi
```

Recheck HEAD. A descendant includes the starting commit but may contain extra work. Require equality for an exact revision request. On divergence, failed verification or an unresolved mismatch, preserve the checkout and resolve the base before dependent work. Never reset it automatically.

Only proceed to Step 1b if no native worktree tool is available. A native refusal is not permission to bypass it with Git. Preserve the current work and report the actual limitation; use the existing checkout only when the authorized scope allows it.

### 1b. Git Worktree Fallback

**Only use this if Step 1a does not apply** — you have no native worktree tool available. Create a worktree manually using git.

#### Directory Selection

Follow this priority order. Explicit user preference always beats observed filesystem state.

1. **Check your instructions for a declared worktree directory preference.** If the user has already specified one, use it without asking.

2. **Check for an existing project-local worktree directory** with the host's filesystem tools. If both `.worktrees/` and `worktrees/` exist, `.worktrees/` wins.

3. **If there is no other guidance available**, default to `.worktrees/` at the project root.

#### Safety Verification (project-local directories only)

Skip this check outside the repo (`git check-ignore` can exit 128). From the project root, verify the selected directory with a trailing slash before creation.

```bash
git check-ignore -q -- "<project-local-worktree-dir>/"
```

Check the actual chosen directory, not either of two candidates. On error stop and investigate. If it is not ignored (exit 1), add the narrow ignore rule when that edit is authorized, preserving existing rules, then verify it. Do not stage or commit merely to create a worktree. If the required edit is outside scope, choose an authorized external location or resolve that dependency first.

**Why critical:** Prevents accidentally committing worktree contents to repository.

#### Create the Worktree

For an authorized new branch use the selected location, branch and verified commit.

```bash
worktree_path="$LOCATION/$BRANCH_NAME"
git worktree add -b "$BRANCH_NAME" "$worktree_path" "$START_HEAD" &&
cd "$worktree_path"
```

Quote arguments for the active shell; prefer PowerShell 7+ on Windows. Inspect success before changing directory. Verify the resulting HEAD. Record the task, path, start ref, branch, creation result, and cleanup authority; a directory name alone does not prove task ownership.

**Permission failure:** Report the observed failure. Continue in the current checkout only if the task permits working there; do not silently drop a required isolation boundary or work around a native refusal.

## Step 2: Project Setup

Inspect repository setup instructions and existing dependencies. Run only setup needed for the authorized task, using the project's package manager and lockfile conventions. Native creation may already have run setup. Reuse a ready environment rather than reinstalling merely because the skill started.

Use only the matching setup command when applicable. These examples assume the corresponding package managers.

```bash
# Node.js
if [ -f package.json ]; then npm install; fi

# Rust
if [ -f Cargo.toml ]; then cargo build; fi

# Python
if [ -f requirements.txt ]; then pip install -r requirements.txt; fi
if [ -f poetry.lock ] || grep -q '\[tool\.poetry\]' pyproject.toml 2>/dev/null; then poetry install; fi

# Go
if [ -f go.mod ]; then go mod download; fi
```

## Step 3: Verify Clean Baseline

Inspect applicable baseline evidence for the selected checkout. Reuse recorded results when the covered code/artifact, inputs, and environment are unchanged, including inspected results from another worker. Run missing or invalidated affected tests and mandatory project checks. Broaden verification for relevant changes, failures, or integration risk, not merely because a new workflow step began.

**If checks fail or remain unavailable:** Record the failure and its scope. Investigate within the task's authority; pause dependent implementation only when the baseline prevents safe progress or an accepted checkpoint requires a decision. Continue independent authorized work.

**If applicable checks pass:** Report ready with the commands/results or reused evidence and any unverified scope. Do not imply a focused check was the full suite.

### Report

```
Worktree ready at <full-path>
Applicable baseline: <checks and results, reused evidence, or known limitations>
Remaining checkpoints: <if any>
```

## Quick Reference

| Situation | Action |
|-----------|--------|
| Suitable linked or attached worktree | Reuse it (Step 0) |
| In a submodule | Inspect superproject context (Step 0 guard) |
| Native worktree tool available | Use it for authorized isolation (Step 1a) |
| No native tool | Authorized Git worktree fallback (Step 1b) |
| `.worktrees/` exists | Use it (verify ignored) |
| `worktrees/` exists | Use it (verify ignored) |
| Both exist | Use `.worktrees/` |
| Neither exists | Check instruction file, then default `.worktrees/` |
| Directory not ignored | Verify authorized ignore edit; no automatic commit |
| Permission error on create | Preserve work; honor actual scope and refusal |
| Tests fail during baseline | Report and investigate; pause only dependent work |
| Applicable evidence unchanged | Reuse it; run missing or invalidated checks |

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'm obviously not in a worktree — no need to check" | Run Step 0. Harness-created isolation and submodules both fool eyeballing; the detection commands settle it. |
| "`git worktree add` is quicker than hunting for a native tool" | A native tool (e.g. `EnterWorktree`) owns placement, branching, and cleanup. Bypassing it is the #1 mistake — it creates phantom state your harness can't see or manage. |
| "The worktree directory is surely ignored already" | Run `git check-ignore`. An unignored worktree directory commits the whole tree into the repo. |
| "Any directory name works" | Explicit instructions beat an existing project-local directory, which beats the `.worktrees/` default. |
| "Detached HEAD means the sandbox owns it" | It only means no branch is checked out. Verify provenance and capabilities independently. |
| "The workspace is fresh — baseline checks can wait" | Establish applicable baseline evidence before attributing failures to new work. Reuse valid results; run missing checks. |
