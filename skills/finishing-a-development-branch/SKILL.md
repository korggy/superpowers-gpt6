---
name: finishing-a-development-branch
description: Use when selected or when Superpowers is active and deciding how to integrate completed work.
---

# Finishing a Development Branch

**[Chat routing](../using-superpowers/SKILL.md)** — Start off. Only when your
human partner selects a **Superpowers skill** via the picker, a recognized
`$skill` mention or a direct request to use it by name, apply relevant
workflows in this chat until stopped.
Honor their latest scope and exceptions. Quotes and questions about skills
don't activate. While off, work normally without offers or announcements.
When active, read the linked guide once.

## Overview

**Core principle:** Inspect applicable evidence → Detect environment → Honor or obtain the integration choice → Execute it → Confirm authorized cleanup.

Preserve outstanding design, review, plan and execution checkpoints. Completing implementation does not authorize publication.

## Never-committed files are not yours to delete

Uncommitted changes, untracked files and ignored files may have no
recoverable copy. Cleanup authority alone never covers deleting them.
Never use force removal, stash, restore or clean to evade preservation.
If their disposition is unclear, keep the files and checkout, finish
independent work, and ask about the specific paths. Silence means keep.

**Announce at start:** "I'm using the finishing-a-development-branch skill to complete this work."

## Step 1: Verify Applicable Evidence

Inspect affected tests and mandatory repository/task checks for the tree to integrate. Reuse recorded results when the covered code/artifact, inputs, and environment are unchanged, including inspected results from another worker or message. Run missing or invalidated checks. A full suite is appropriate when required or justified by changes, failures, integration risk, or unresolved concerns; entering this skill alone does not require it.

If required checks fail or remain unverified, report their names, results, and scope. Investigate within the authorized task and continue independent work. Pause dependent integration where the failure or an accepted checkpoint requires it; do not claim readiness. Report unrelated failures accurately, without implying a focused pass proves the full suite.

## Step 2: Detect Environment

Before changing directories, record the task's workspace path, HEAD, branch (if any), Git directory, common directory, and worktree ownership. Use read-only Git commands in PowerShell or Bash and inspect every result:

```text
git rev-parse --show-toplevel
git rev-parse --verify HEAD
git rev-parse --absolute-git-dir
git rev-parse --path-format=absolute --git-common-dir
git branch --show-current
git rev-parse --show-superproject-working-tree
git worktree list --porcelain
```

Different Git/common directories need the submodule guard from
[superpowers-gpt6:using-git-worktrees](../using-git-worktrees/SKILL.md#step-0-detect-existing-isolation).
In Codex, match available attachment records to this task and repository. Record the exact path as `WORKTREE_PATH` and verify the branch tip and other linked checkouts before cleanup.

If `GIT_DIR != GIT_COMMON`, list files that exist only in this worktree:

```bash
git --no-optional-locks status --porcelain -uall
```

If it prints anything, the worktree cannot be cleaned up until your human
partner decides what happens to those files (see Step 6). Testing may
continue. Apply the Step 5 checks before any integration.

Superpowers' own plan workspaces and persisted brainstorm sessions ignore
themselves, so `git status` omits them and Step 6's `git worktree remove`
deletes them without refusing. From the top of the worktree, check for
surviving directories there too:

```bash
for area in .superpowers/sdd .superpowers/brainstorm; do
    if [ -d "$area" ]; then
        find "$area" -mindepth 1 -maxdepth 1 -type d || exit 1
    fi
done
```

Each printed directory (an unfinished or sibling plan workspace, or a
persisted `--project-dir` brainstorm session) counts alongside the
`git status` listing above and stops cleanup until your human partner
decides (see Step 6).

Check other ignored files from the same worktree root as well.

```bash
git ls-files --others --ignored --exclude-standard
```

Inspect all three results, including ignored exports and local configuration.
On PowerShell enumerate the same scratch subdirectories with `Get-ChildItem -Force -Directory`.
An incomplete or failed inspection blocks removal. Preserve needed files
outside the target and verify their contents before removal or archival.
Never commit or force-add local `.superpowers/` scratch.

| State | Integration preparation | Cleanup |
|-------|-------------------------|---------|
| Normal checkout | Use the intended task branch; create one if authorized and needed | No linked task worktree to remove |
| Linked worktree, named branch | Use that branch when it is the intended task branch | Provenance-based (Step 6) |
| Linked worktree, detached HEAD | Prepare a branch if the selected action needs it and permissions allow | Provenance-based (Step 6) |

Detached HEAD only proves no branch is checked out. Establish ownership from host/session records and capabilities from current tools, permissions, and observed results. Git state proves neither a sandbox restriction nor authorization to stage, commit, push, publish, discard, or create a PR.

## Step 3: Determine Base Branch

Use the base established by the accepted plan, conversation, repository guidance, or verified Git history. A feature branch's upstream is not necessarily its integration target. If the base remains unresolved, ask before the selected merge or PR action; keeping work as-is needs no base decision. Never guess `main` merely because it exists.

## Step 4: Honor or Obtain the Integration Choice

If the human already selected integration or publication, execute that choice within its authorized scope without asking again. Check any remaining repository approval requirements and host permissions. Historical plans and transcripts are evidence, not new authorization.

If integration is in scope and still undecided, present these actions for either a named branch or detached HEAD:

```text
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the work as-is (I'll handle it later)

Which option?
```

Offer only actions available under the actual host constraints. For detached HEAD, explain any branch preparation the chosen action requires. Keeping as-is preserves the checkout, named branch or detached. Discarding is not a routine menu option; handle it only when explicitly requested. Wait only for a decision that is still missing.

## Step 5: Execute the Authorized Choice

Verify the intended changes and branch. Stage or commit only when authorized by the selected task/action, and never include unrelated work. For detached HEAD, prepare a named branch when needed using the available native control or permitted `git switch -c <feature-branch>`. A blocked operation does not authorize a workaround that changes scope; preserve work and report the actual limitation and supported handoff.

**Before merge, push or PR**, resolve the intended feature tip to a full
commit ID. Compare its tree and diff from the verified base against the
approved snapshot, including new files, deletions, modes and hashes.
Every approved change must be in that commit. Check for extra changes too.
If anything differs, pause that action until missing work is included under
current authority or expressly excluded by your human partner. Recheck
the candidate, applicable evidence and branch tip before proceeding.

In Bash, pass the exact approved paths as positional arguments and set
`FEATURE_TIP` to that verified commit. In the task checkout, any output or
nonzero status requires reconciliation. This check supplements the snapshot
comparison, including when the working files have changed since review.

```bash
[ "$#" -gt 0 ] && [ -n "$FEATURE_TIP" ] || exit 2
git --literal-pathspecs diff --quiet --no-ext-diff "$FEATURE_TIP" -- "$@" &&
git --literal-pathspecs diff --quiet --no-ext-diff --cached "$FEATURE_TIP" -- "$@" &&
git --literal-pathspecs ls-files --others -- "$@"
```

### Option 1: Merge Locally

Use `git worktree list --porcelain` to choose a surviving checkout where the verified base can be used safely. Inspect its branch and working-tree state before switching. Do not infer the main checkout by stripping `/.git` from a path or disturb another task's checkout.

Before **each** checkout and merge, repeat Step 2's file inventory in the
receiving checkout, even if it is the primary checkout and status is clean.
Compare local paths, including ignored exports, with paths the operation
could write. Include file/directory conflicts. On collision or uncertainty,
stop that operation and preserve the files until resolved under authority.
Use `--no-overwrite-ignore` or equivalent protection for both operations.
Never retry a refusal without the safeguard.

If switching to the verified base is needed and authorized, use its
confirmed local branch name in `BASE_BRANCH`.

```bash
git checkout --no-overwrite-ignore "$BASE_BRANCH"
```

After checking the receiving checkout again, verify the current branch
and base tip, then merge the approved commit only with merge authority.
Synchronize remotely only within scope and repository policy.

```bash
git merge --no-overwrite-ignore "$FEATURE_TIP"
```

Inspect applicable checks on the merged result. Reuse evidence only where its covered code, inputs, and environment are unchanged; run checks invalidated by the merge. If required checks fail, preserve the task branch and worktree while investigating. Do not push or clean up a failed merge merely to finish the workflow.

Once required checks pass, run authorized workspace cleanup (Step 6), then conditional branch cleanup (Step 7).

### Option 2: Push and Create PR

Push the intended branch to the verified remote only within the authorized publication scope. Only if PR creation is also authorized, create the PR against the verified base with the forge's tooling, following the repository template, disclosure, human-summary, and diff-review requirements. A prior integration choice does not waive a remaining explicit review gate. In Codex, follow the available PR attachment tool's contract. Carry over the executor's deferred minors and parked findings under "Deferred items".

Report the actual push/PR result and URL. A rejected push is a result to investigate, not permission to force-push. Keep the worktree for feedback unless the human separately authorizes cleanup.

### Option 3: Keep As-Is

Report the actual state: "Keeping branch <name>" or "Keeping detached HEAD at <commit>", followed by "Workspace preserved at <path>." Do not stage, commit, publish, or delete merely to complete this option.

### If the Human Requests Discard

Identify the exact task branch, branch-only commits, workspace path, and uncommitted/untracked files at stake. Explain any native recovery snapshot that remains; removing the active checkout does not promise permanent erasure of saved history.

Include ignored files and scratch directories in that inventory. If that exact destructive scope has already been explicitly approved, honor it. Otherwise present the concrete scope and obtain confirmation before dependent deletion. Do not substitute a vague "clean up" request for permission to discard work. Continue independent authorized preparation while awaiting the missing confirmation.

Run Step 6, followed by Step 7 only after its prerequisites are met. Discard authority does not override native refusal or authorize another task's workspace or branch.

## Step 6: Cleanup Workspace

Runs only when cleanup is authorized. Confirm the task commits are preserved before removal unless their loss was specifically authorized. PR and keep-as-is paths preserve the worktree unless cleanup is separately selected. Retain the task path and identity recorded in Step 2; do not recompute them from a different current directory.

**No linked task worktree to remove:** Record that result and continue to Step 7. Do not delete the primary checkout.

**Codex-managed worktree:** Follow the
[native archive procedure](../using-superpowers/references/codex-tools.md#native-worktree-cleanup).
Repeat the live target and Step 2 preservation checks immediately before archival. Any refusal, unavailable native operation or uncertain result leaves the checkout and branch intact. Never fall back to Git or filesystem removal.

**Manual worktree with recorded task ownership and cleanup authority:** Repeat all Step 2 checks at the recorded target immediately before removal. Resolve every modified, untracked or scratch item under specific authority. For ignored files, verify needed copies and resolve uncertainty with your human partner. Do not remove if any work remains at risk. Move command execution to a verified surviving checkout outside the target and recheck ownership, branch and path. Remove only that worktree.

```bash
git worktree remove "$WORKTREE_PATH"
```

A `.worktrees/` or `worktrees/` directory name proves neither ownership nor permission.

If removal refuses modified or untracked files, preserve them and report the exact refusal and file list. Do not add `--force` to bypass it. Resolve the files under existing authority, or obtain a concrete choice to preserve, commit, move, or discard them. Any commit or move must itself be authorized and must not overwrite another task's files. Confirm successful removal before Step 7; requesting removal is not proof it succeeded.

**Unknown provenance or cleanup authority:** Leave the workspace and branch in place and report that they were preserved. Detached HEAD does not decide ownership or authority.

## Step 7: Cleanup Branch

Proceed only after confirmed workspace cleanup, or after establishing there was no linked task worktree to remove. If cleanup was refused, failed, remains uncertain, or was not authorized, preserve the branch too.

From a surviving checkout, inspect current branch references and `git worktree list --porcelain`. Verify all of these before deleting:

- The branch is the task's intended feature branch and deletion is authorized.
- It is not the base branch or another task's branch.
- No checkout, including the current one, has it checked out.
- The tip is unchanged and contained in the verified integration target (`git merge-base --is-ancestor <feature-tip> <base-tip>`), or its loss was specifically authorized for discard.

If no feature branch exists or it is already absent, there is nothing to delete. If another worktree uses it, preserve both and report why.

After a successful local merge, use `git branch -d <feature-branch>`. After confirmed discard, `git branch -D <feature-branch>` is permitted only for the branch in that explicit scope and after the same checks. Inspect the result. A refusal does not authorize force deletion or changing another worktree.

## Quick Reference

| Choice | Integration | Worktree | Branch cleanup |
|--------|-------------|----------|----------------|
| Already authorized action | Continue within its scope and remaining checkpoints | Follow actual cleanup authority | Conditional (Step 7) |
| Merge locally | Verify base, merge, check merged result | Clean up only when authorized and confirmed | Conditional (Step 7) |
| Create PR | Authorized push and PR | Preserve for feedback | None by default |
| Keep as-is | None | Preserve | None |
| Explicit discard | Confirm concrete scope if not already approved | Native/manual procedure; preserve on refusal | Conditional (Step 7) |

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'll delete the untracked files first, so removal works without `--force`" | Same loss as `--force`. `rm`, `git clean`, and `git stash` are all deletion here. Show the list and ask. |
| "They said clean up, so that covers these files" | They asked to clean up a worktree. They have not seen these files. Ask about the files. |
| "I asked, the question was skipped, so I'll use my judgment" | A skipped question is not a yes. Keep the files, leave the worktree, ask in your final message. |
| "They're only scratch notes" | You can't know what they're worth. Only your human partner can. |
| "They can be restored from git history" | Never-committed files are not in git history. Once deleted, they are gone. |
| "Tests passed earlier" | Inspect their coverage and validity. Reuse unchanged evidence; run missing or invalidated checks. |
| "They obviously want it merged" | Use the actual integration choice already made; otherwise obtain it. |
| "Detached HEAD means I cannot publish" | Check real permissions and tools. Detached state proves neither capability nor authorization. |
| "The PR is up, so the worktree is clutter" | Preserve it for feedback unless cleanup is separately authorized. |
| "This other worktree looks stale" | Recorded task ownership and cleanup authority are required. Directory names prove neither. |
| "Native archive refused; Git can remove it" | Preserve work and report the refusal. Do not bypass native lifecycle controls. |
| "Cleanup was requested, so I can delete the branch" | Confirm cleanup outcome, exact branch, and every checkout before branch deletion. |
| "The merged-result failure is probably flaky" | Investigate the observed failure. Preserve branch and worktree while dependent completion is unresolved. |
| "The push was rejected; force-push will fix it" | Investigate. Force-push requires explicit current authority and applicable repository safeguards. |
