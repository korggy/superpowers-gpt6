# The Branch Guard

Use before starting a plan or dispatching its first task. Inspect
`git branch --show-current`, `git rev-parse --verify HEAD`, the checkout
path, status and any host attachment. Verify the intended plan base,
including unpushed local commits. Record it separately from each task's
BASE. Capture relevant pre-existing edits and intended new files for
[review](review-snapshot.md). Preserve ignored work too.

- On `main`, `master` or another protected branch, require explicit
  permission to work there. If a task branch or isolation is authorized,
  use that scope and [the worktree workflow](../../using-git-worktrees/SKILL.md).
  Otherwise resolve the missing choice before editing.
- Reuse a suitable task checkout. Detached HEAD means no branch is checked
  out. It does not require a new worktree or branch for local work.
- Confirm any new checkout's identity, path and base before edits.
  If the repo has no commit yet, report the limitation of commit-based
  helpers. Do not create an initial commit to make them run.

An implementation request alone never authorizes automatic branching,
a `.gitignore` commit, staging, pushing or publication. Record the selected
checkout and branch or detached HEAD in the ledger and final handoff.
