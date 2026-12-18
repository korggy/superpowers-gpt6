# Codex tool contracts

Use the current tool catalog, including deferred tools, and inspect the
schema before acting. Capabilities vary across sessions. Tool availability
and workflow selection grant no extra authority. Keep personal configuration
unchanged.

## Subagent dispatch

Delegate only within the current assignment and host rules. Put the role,
scope, inputs, permissions and requested report in `message`. Supply a
`task_name` when required. Omit unsupported fields such as `agent_type`.

- Inherit model and reasoning settings by default. For full history use
  `fork_turns: "all"` and omit overrides. Full-history forks reject
  `model`, `reasoning_effort` and role overrides.
- For isolated tasks and independent reviews use `fork_turns: "none"` with
  a self-contained brief. Only pass settings explicitly requested and
  supported by the current allowlist. If history and override requirements
  conflict, resolve that conflict before dispatch.
- Keep the original implementer for fixes. Where available, `followup_task`
  delivers the finding and starts a turn even when idle. `send_message`
  alone cannot wake an idle implementer. Use only available lifecycle tools.
  If the implementer cannot be resumed, report the limitation before
  assigning an authorized replacement.

## Waiting on children

Do independent authorized work first. When idle, use the event wait
(`wait_agent` where available). Choose a supported `timeout_ms` within
the host's blocking limit and time remaining before your next required
update. For example, 35 seconds into a 60-second update window leaves at
most 25000 ms. If the minimum wait won't fit, update first. On wake handle
new results or instructions. Reconcile a missing report when needed.
Avoid repeated status polling.

## Environment detection

Use the read-only Git inspection in
[superpowers-gpt6:using-git-worktrees](../../using-git-worktrees/SKILL.md#step-0-detect-existing-isolation).
Different Git/common directories require the submodule guard before being
treated as a linked worktree. An empty branch name means detached HEAD:
no branch is checked out. It proves neither ownership, sandbox restrictions,
nor permission to publish.

Establish provenance from the host's worktree records or the session's
creation record. Establish capabilities from current tools, permissions,
and observed results. Establish authorization from the human's request and
applicable instructions, independently of Git state.

## Native worktree setup

1. Inspect current attachments (for example, `list_artifacts` if offered).
   Match task, repository, path, intended revision and local changes.
   Reuse a suitable checkout. Record identity and path.
2. When authorized, prefer native tools for the needed operation.
   `attach_worktree` can attach an existing checkout where supported.
   For a new one, supply the verified commit to `create_worktree` as
   `ref` if supported. Check what will be copied and preserve uncommitted
   and ignored work in the original checkout.
3. For a pending operation, use the returned `operationId` with the host's
   status tool until confirmed. Space unchanged checks farther apart.
   Use the returned workspace path for all subsequent commands, even if
   the shell didn't move. Verify the base before setup or edits.
4. If native creation is unavailable and manual creation is authorized,
   explain before writing that Codex App may keep its diff, branch and PR
   controls bound to the original checkout. Confirm any required attachment.
   A native refusal blocks that operation. Never bypass it with Git.

## Codex app finishing

Honor an already authorized integration choice subject to remaining review
and approval requirements. If a named branch is necessary and authorized,
prefer native controls where available. If blocked, preserve the work
and report the actual limitation. Use the current PR attachment contract
(e.g. `attach_pull_request` by URL) when applicable.

### Native worktree cleanup

1. Verify cleanup authority, ownership and the live target. Match the
   exact attachment to this task, its repository, workspace path and branch
   or detached revision. Inspect branch topology and file preservation in
   [finishing-a-development-branch](../../finishing-a-development-branch/SKILL.md#step-2-detect-environment).
2. Check the archive contract for exclusions. Preserve needed ignored files
   separately and verify them outside the worktree before archival. Never
   assume a recovery snapshot covers them.
3. If `archive_worktree` takes an attachment identity, call it
   with that exact `identityKey` as `root`. Use only the live schema.
   Never guess an identity from a path or archive the chat instead.
4. Confirm the result and recheck active worktrees and branch references
   before separately authorized [branch cleanup](../../finishing-a-development-branch/SKILL.md#step-7-cleanup-branch).
   If archival is unavailable, refused or uncertain, leave the checkout
   and branch intact and report the limitation. Never bypass native
   controls with Git or filesystem deletion.
