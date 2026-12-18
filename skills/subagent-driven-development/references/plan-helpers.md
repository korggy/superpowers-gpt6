# Plan helpers by shell

The `superpowers-gpt6` helpers use PowerShell 7+ and Git on Windows. Bash is
optional. Invoke each helper by its absolute path in the installed skill.
The current working tree owns Git operations, workspace, and ledger, including
when the plan lives in a separate checkout. The three SDD helpers accept a
leading `-C DIR` in either shell. Relative plan and output paths resolve from
that directory. Run the two executing-plans helpers from the intended worktree.
Workspace and brief creation work before the first commit. Starting or closing
a task and generating a review package require a commit.

| Helper | Arguments after the helper path |
| --- | --- |
| `sdd-workspace.ps1` | `[-C DIR] PLAN_FILE` |
| `task-brief.ps1` | `[-C DIR] PLAN_FILE TASK_ID [OUTFILE]` |
| `review-package.ps1` | `[-C DIR] PLAN_FILE BASE HEAD [OUTFILE]` |
| `task-start.ps1` (executing-plans) | `PLAN_FILE TASK_ID` |
| `task-done.ps1` (executing-plans) | `PLAN_FILE TASK_ID BASE -- TEST_COMMAND [ARGS...]` |
| `task-done.ps1` with existing evidence | `PLAN_FILE TASK_ID BASE --evidence LOG_FILE VERIFIED_HEAD EXIT_CODE COMMAND_LABEL` |

In an existing PowerShell 7 session, use the call operator and argument arrays
when needed. Quote the `'--'` delimiter when calling a script directly so that
PowerShell passes it through. Older versions can change quotes and empty
arguments when launching another `pwsh` process.
For ordinary arguments, `pwsh -NoProfile -File HELPER.ps1 ...` also works.

```powershell
$ep = 'C:/path/to/superpowers-gpt6/skills/executing-plans/scripts'
& "$ep/task-start.ps1" 'docs/feature plan.md' 1
# Use the BASE printed by task-start and the task's actual verification command.
& "$ep/task-done.ps1" 'docs/feature plan.md' 1 BASE '--' dotnet test --filter ParserTests
```

In Bash, use the extensionless helpers with explicit `bash`, including after
archive extraction strips execute bits. Nested helper calls also use Bash.
On Windows, enter literal arguments in the shell running the helper. A
Windows launcher can reinterpret quotes before Git Bash starts.

```bash
ep='/path/to/superpowers-gpt6/skills/executing-plans/scripts'
bash "$ep/task-start" 'docs/feature plan.md' 1
bash "$ep/task-done" 'docs/feature plan.md' 1 BASE -- npm test -- parser
```

Both shells use `.superpowers/sdd/<plan-basename>/`, `plan-path` ownership
markers, and the same `progress.md` completion format. Same-basename plans
receive parent-directory and, if needed, numeric suffixes up to 100. Both
shells recognize native Windows and Git Bash ownership markers. The first
claim adopts any legacy workspace with no marker and preserves its files.
Existing ignore rules are preserved. Serialize changes to the same plan in
one checkout because those runs share a ledger.

If the plan moves or is deleted, supply its original path. An existing
marker still identifies its workspace. A requested brief must already be
cached under that exact task ID. The helper warns when serving a cached
brief. A new plan location gets its own marker and workspace.

Use English `Task` headings. IDs are alphanumeric, optionally dot-separated,
with at least one digit, such as `6`, `6b`, `A1`, or `2.1`. Match the ID
case-sensitively as a whole. Every ID in a plan must have a distinct spelling
when case is ignored. This keeps brief and log filenames distinct on Windows.
A deeper child with the parent's ID followed by a letter or dot stays in
the parent brief. Headings inside backtick or tilde fences are ignored,
including longer fences with up to three leading spaces. Missing or duplicate
task headings and unclosed fences hiding a boundary preserve the previous
output. A trailing unclosed fence hiding no task heading emits a warning.

Briefs include the plan header and Global Constraints. They omit the
controller dispatch quote, introductory phase text and trailing rules.
The last task stops at a plan-level heading. Read any plan-wide closing
instructions separately. Use existing parent directories for explicit
outputs. Helpers stage briefs and review packages before replacement.

`review-package` needs a nonempty commit range with HEAD descended from
BASE. It includes commit bodies, a file summary and the net diff. Use a
separate snapshot of any uncommitted changes, including intended new files.
`task-start` prints the brief path and full BASE commit. `task-done`
validates the plan, task and ancestry before invoking verification. A
successful check can cover work at the same HEAD. Only exit 0 with an
unchanged HEAD records completion. The entry includes the exit status, log
filename and final nonblank line or `(no output)`. The helper retains the
log on command failure and returns that command's status.

Everything after `--` is an executable and literal arguments. The helpers do
not evaluate a command string. On Windows the native helper supports `.exe`,
`.com`, and `.ps1` entry points. A `.ps1` file runs in `pwsh -NoProfile -NonInteractive
-File`. `.cmd` and `.bat` wrappers are rejected. Use a native entry point or an
appropriate interpreter for other script types. PowerShell functions, aliases,
and cmdlets are not executable entry points. A verification script must return
a nonzero exit code when checks fail. For native commands inside `.ps1`,
propagate `$LASTEXITCODE`. Pipelines or other shell expressions belong in a
script run by its intended interpreter.

The PowerShell log captures text stdout followed by text stderr, draining both
pipes concurrently. It does not preserve chronology between streams. The last
log line may come from stderr even on success. Bash redirects both streams to
one log as the command writes them. Neither helper treats stderr text alone as
a failing exit status. The console displays the last five log lines and the
ledger result. Command descriptions escape newlines to keep one ledger record
per completion.

When applicable verification already ran, use `--evidence` instead of rerunning
checks. Supply its saved text log, the verified commit hash, its real exit
code (0–255), and a meaningful command label. The commit must match HEAD. The helper
checks the revision and reported status. You must check log provenance,
coverage and applicability. Compare the inputs, environment and any
uncommitted files with the verified state even when the commit is unchanged.
Rerun affected checks for changed inputs. Record the covered state in the
log or label. The helper copies the log into the workspace and identifies
its source in the ledger.

```powershell
& "$ep/task-done.ps1" 'docs/feature plan.md' 1 BASE --evidence 'artifacts/parser-tests.log' VERIFIED_HEAD 0 'dotnet test --filter ParserTests'
```

Exit 2 indicates invalid arguments, a missing plan or log, a bad revision
or an I/O error. Exit 3 indicates an unknown or ambiguous task, an invalid
range or changed HEAD. Exit 4 means a fence obscures the task boundary.
Native command lookup and launch failures return 127 and 126 respectively.
Otherwise `task-done` returns the verification status. Helpers never commit,
push or deploy changes.
