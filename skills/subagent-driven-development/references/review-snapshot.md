# Review the actual candidate

In the task checkout verify the assigned BASE and current HEAD against the
ledger or request. Check `git --no-optional-locks status --porcelain -uall` and identify intended
paths. Preserve pre-existing changes. Exclude unrelated files and separate
overlapping hunks against the recorded starting state. If the boundary is
unclear, report the gap before drawing conclusions.

## Choose the package

**Clean, committed plan work.** Only for a nonempty descendant range covering
the assignment, run the [plan helper](plan-helpers.md) from that checkout.
Use PowerShell 7+ on Windows. In Bash run
`bash scripts/review-package PLAN_FILE BASE HEAD` by its absolute path.
Pass the printed file path. Verify the package includes all intended
changes. For a standalone review without a plan, inspect the verified
range directly.

**Uncommitted, mixed or same HEAD.** Skip the commit-only helper.
Collect the net tracked patch against BASE (including any commits),
the staged and unstaged views separately, and intended untracked files.
For example, in Bash set `BASE` to the verified hash and supply the scoped
paths as nonempty positional arguments, including both sides of renames.
Use the same Git options with a path array in PowerShell.

```bash
[ "$#" -gt 0 ] && [ -n "$BASE" ] || exit 2
git --literal-pathspecs diff --no-ext-diff --no-textconv --binary -U10 "$BASE" -- "$@"
git --literal-pathspecs diff --no-ext-diff --no-textconv --binary -U10 --cached -- "$@"
git --literal-pathspecs diff --no-ext-diff --no-textconv --binary -U10 -- "$@"
git --literal-pathspecs ls-files --others --exclude-standard -- "$@"
```

The last command lists names only. Include full intended new-file contents.
Never stage, commit or modify the index to obtain a review.

## Preserve each round

Record BASE, HEAD, scoped paths, exclusions, deleted paths, file modes and
hashes of the actual candidate files. Include the patches, verification
commands or methods, logs, covered inputs and environment, results and gaps.
Keep an immutable copy of the scoped files in a fresh directory per round,
preserving relative paths and link targets. Keep patches and logs outside
that directory. Use authorized private scratch, never unrelated files or
secrets. For a read-only review, use existing evidence or inspect directly
without writing. Recheck status with the same no-lock command and verify
hashes before accepting a verdict.
If anything relevant changed, refresh the affected review and checks.

## Fix review

Save the reviewed snapshot **before** the implementer starts a fix.
Capture the revised candidate the same way. If both endpoints are clean
commits, use their verified nonempty descendant range. Otherwise compare
the two snapshots directly, including the tracked and intended new files,
even when both HEADs are identical. Include the union of both path sets.

Compare the saved file directories with Git in Bash or PowerShell 7+.

```bash
git diff --no-index --no-ext-diff --no-textconv --binary -U10 -- "$BEFORE" "$AFTER"
```

Exit 1 means differences, 0 means identical. Investigate other failures.
Compare staged and unstaged patches and metadata too. Give the reviewer
both snapshot identities, the actual before/after diff, findings and
revised evidence. A fresh diff against BASE alone misses what changed in
the fix. If the prior snapshot is missing, disclose the gap and review the
full revised candidate without claiming a verified fix-only comparison.
