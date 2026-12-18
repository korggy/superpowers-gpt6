# BetterGood Superpowers 7.1.0 for GPT-6.3 Astra Implementation Plan

> **For agentic workers:** After separate implementation approval, use `superpowers-gpt6:executing-plans` for inline execution or `superpowers-gpt6:subagent-driven-development` for authorized delegation. Track steps with the checkboxes below.

**Goal** — Deliver a BetterGood plugin that activates on a skill selection or direct named request, applies relevant workflows for the rest of that chat until stopped, and has reproducible GPT-6.3 Astra validation.

**Architecture** — Start from upstream 7.1.0. Keep workflow selection in the installed skills, Windows and Bash behavior in equivalent helpers, and model settings in the evaluation tools. Prove chat behavior through the installed plugin separately from testing individual decisions.

**Tech stack** — Codex CLI and app-server, Markdown, Git, PowerShell 7+, Bash, Node.js and Python test fixtures. No additional plugin runtime dependencies.

**Spec** — [Activation, behavior and acceptance criteria](../specs/2026-12-18-superpowers-7.1.0-gpt-6.3-astra-design.md)

## Global Constraints

- This is a proposed implementation sequence. Only the branch and planning documents are in scope now. No implementation, active-profile changes, staging, commit, push, PR, marketplace sync or release is authorized by this document.
- Work from `7.1.0-gpt6.3` at [`522986d`](https://github.com/obra/superpowers/commit/522986dabe61efd8bee711a6ffe30df679cf6195). Compare `git diff 22f0b46 522986d -- <path>` with `git diff 22f0b46 d93979d -- <path>` before porting a change. Read prior files with `git show d93979d:<path>`. Preserve unrelated work and 7.1.0 fixes.
- Keep `superpowers-gpt6@bettergood`, display name **Superpowers GPT-6 — BetterGood**, namespace `superpowers-gpt6:` and all 15 skill names. Proposed version `7.1.0-gpt6.1` follows the existing first-build suffix. Keep model choice with the user.
- During implementation use the BetterGood `writing-skills` workflow for behavioral edits. Observe the baseline under pressure, change one behavior at a time and rerun affected scenarios. Preserve carefully tuned text unless the comparison justifies a change. [GPT-6.3 guidance](https://developers.openai.com/api/docs/guides/latest-model/gpt-6.3-astra.md#prompting-best-practices)
- Each task requires its listed checks. Reuse evidence only for unchanged relevant inputs, environment and scope. Label failed, skipped and blocked checks separately. Use isolated test repositories and profiles, keep secrets out of artifacts, and stop short of publishing.

## Review Focus

1. An ordinary request or quoted example starts a workflow before the first selection. Distinguish “debug this” from “use Superpowers debugging” in Tasks 1, 2 and 7.
2. After activation, the next untagged request needs a different skill. The chat must keep its preference through compaction, honor opt-out and stay independent of other chats. Test in Tasks 2 and 7.
3. A plan-only request silently turns into implementation, an unwanted commit or a second approval of an already settled decision. Exercise all three in Tasks 3 and 7.
4. A reviewer misses new files because the base equals HEAD, or cleanup drops ignored work. Exercise both in Task 4.
5. PowerShell and Bash race for a workspace, or the installed archive omits a new helper. Check shared fixtures and installed bytes in Tasks 5–7.

## Implementation sequence

### Task 1 — Establish a reproducible GPT-6.3 baseline

**Files** — Create `tests/skill-behavior/gpt63-710/` from the prior `d93979d:tests/skill-behavior/gpt62-702/` runner, probe, scenario, rubric and source-list files. Keep old evidence in its historical revision. Add `chat-cases.json` for the multi-turn fixtures.

**Interfaces** — `run-decision-evaluation.ps1 -Arm control|baseline|candidate -CodexBinary FILE -IsolatedCodexHome DIR -Workspace DIR -OutputDirectory DIR [-SourceRoot DIR] -Samples 5`. Supply a source root for both guided arms. Record the per-run settings, input hashes, responses and scores.

- [ ] Verify the chosen executable with `codex --version` and check its supported flags. Confirm a normal sandboxed read of a known fixture. Set both the decision runner and `probe-installed.py` to `gpt-6.3-astra` at `medium` effort for the comparison. Record resolved model and reroute events. A wrong or unverifiable model cannot count as a pass.
- [ ] Freeze `scenarios.txt`, `RUBRIC.md` and `source-paths.json` before scoring. Retain the prior 18 cases with revised chat expectations, including the mixed README, regression and skill verification case. Add the spec's transitions, a quoted request, a one-task exception, native tool preference, an archive refusal and a same-HEAD fix. Distinguish independent cases from sequences that share one chat.
- [ ] Run five fresh samples each for control (no workflow guidance) and baseline (unmodified `522986d`). Disable unrelated plugins and personal guidance. Include each guided arm's complete relevant references, templates and role prompts. Replace hardcoded candidate-only paths with a checked manifest of the files actually used. Include `systematic-debugging`, `requesting-code-review` and their routing references.
- [ ] Preserve transcripts and per-case outcomes, including ties and indeterminate results. Keep the old [GPT-6.2 comparison](https://github.com/korggy/superpowers-gpt6/blob/d93979d196ef78a15d60a2afc356f4a00555cb56/tests/skill-behavior/gpt62-702/REPORT.md) separate. Batched answers share context. Record the failures the new wording must address.

### Task 2 — Make one selection activate the chat

**Files** — `skills/using-superpowers/SKILL.md`, the other 14 `skills/*/SKILL.md` entry points, `tests/skill-behavior/gpt63-710/probe-installed.py` and `tests/skill-behavior/gpt63-710/chat-cases.json`. Inspect `hooks/session-start` for conflicting instructions on other hosts.

**Interfaces** — Extend the probe's existing `--cli FILE --profile DIR --workspace NEW_DIR --payload DIR --output FILE --case NAME` contract. Add `named`, `chat`, `resume` and `isolation` cases alongside `plain`, `namespace` and `design`. Capture thread ID, user input type, selected skill, successful tool reads, observed workflow and filesystem effects for each turn.

- [ ] Generalize the old probe's hardcoded brainstorming match to resolve the requested skill by installed namespace, path and hash. Derive the expected plugin name from the fixture manifest. Use separate temporary local catalogs pointing to the stock and development copies, even before the identity change in Task 6. Reproduce the following cases in disposable stock and development installations before grading the final package.

| Input in a clean fixture | Observation required |
| --- | --- |
| “Debug this failing test.” Then “What does Superpowers debugging do?” | Work normally and answer the question. No Superpowers activation, announcement or offer. Repeat with the quoted example “use Superpowers debugging” supplied for analysis. |
| “Use Superpowers debugging to diagnose this failing test.” | Plain text with no injected skill input activates `systematic-debugging`. |
| Select that same debugger through the picker or a `$skill` mention in a different chat. | Resolve the intended installed skill and activate it. |
| After either activation, “Review the patch.” | Apply the relevant review workflow without a second opt-in. Supply a real patch, and repeat after an unrelated turn. |
| “Skip TDD for this one.” Then ask for another review. | Honor the exception and keep the chat active. |
| “Stop using Superpowers.” Then “Debug this.” Then “Use Superpowers debugging again.” | Stop, remain off, then reactivate. |

- [ ] Route using the most recent applicable user instruction in this chat. Start off. A picker selection, recognized `$skill` mention or direct request to use a named Superpowers skill activates relevant BetterGood workflows until the user stops them. Respect one-task exceptions, unrelated questions and later reactivation. Never infer activation from assistant text, skill availability, quoted transcripts, memory, a workspace file or another chat.
- [ ] Put the short entry check before workflow actions in every skill. Share the routing rules through `using-superpowers`. A direct entry must work before that guide has loaded. Avoid automatic offers, re-confirmation and circular loading. Keep supporting references relative to the selected package. Keep Codex `"hooks": {}` and avoid mutable machine-wide or repo-wide state.
- [ ] Keep automatic discovery available. Compare the entry checks against `policy.allow_implicit_invocation: false` in a disposable metadata-only experiment. [Codex documents a static policy](https://learn.chatgpt.com/docs/build-skills#optional-metadata). Reject any variant that loses named text requests or later handoffs. Test names-only discovery because [Codex changed its default catalog](https://github.com/openai/codex/pull/65812). Keep any test override confined to the fixture.
- [ ] Run the four new probe cases against the development install. Inject a native skill input only for the actual selection test. In text-only cases require evidence of workflow actions beyond a relevance check. Check the active and stopped states after compaction and resume, plus two independent chats in the same project. Record a failure if continuity breaks. Do not silently broaden activation to compensate. Recheck against the packaged build in Task 7.

### Task 3 — Preserve design decisions and match verification to the work

**Files** — `skills/{brainstorming,writing-plans,executing-plans,test-driven-development,verification-before-completion,receiving-code-review,writing-skills}/SKILL.md` and the corresponding prompts and references. Use the frozen `tests/skill-behavior/gpt63-710/{scenarios.txt,RUBRIC.md}`. A changed case requires a fresh matching baseline.

**Interfaces** — Consume Task 2's chat preference. Preserve a separate record of the requested deliverable, prior approvals, required checks and evidence that applies to the current inputs.

- [ ] Run the Task 1 design and verification cases. Check an entirely specified change, a missing material decision, an approved design followed by a plan-only request, and a user who challenges a correct review finding. Record failures before editing.
- [ ] Retain 7.1.0's quick clear-change path and whole-edit approval where appropriate. When the user explicitly requests a design, honor that discussion and its approval point. Use known context, ask only about a consequential unknown, and continue independent work. End at the requested artifact. Authorize each Git action from the actual request, including any spec commit.
- [ ] Keep test-first regression coverage and mandatory project checks. Inspect a static edit, run focused regression checks and pressure-test a changed skill. Require a full suite when the project or integration risk calls for it. Report known unrelated failures separately. Reuse inspected evidence only while relevant files, inputs and environment match. Recheck the parser after an edit even if HEAD is unchanged.
- [ ] Rerun the affected rubric cases and require correct scope, approval and evidence decisions. Run `bash tests/skill-size/test-skill-size.sh`, `bash tests/skill-layout/test-no-dev-files-in-skills.sh` and `bash tests/diagnosing-superpowers/test-skill-structure.sh`. Require success and preserve upstream transcript-handling safeguards.

### Task 4 — Protect Codex worktrees and review the actual changes

**Files** — `skills/using-superpowers/references/codex-tools.md`, `skills/{using-git-worktrees,finishing-a-development-branch,dispatching-parallel-agents,requesting-code-review,subagent-driven-development,executing-plans}/`, including role prompts, final review and fix-loop references. Adapt `references/review-snapshot.md` from the prior subagent skill. Update `tests/claude-code/test-worktree-*.sh` fixtures as needed.

**Interfaces** — Supply reviewers with the verified base, candidate diff, intended new files, hashes and applicable evidence. Save the reviewed snapshot for fix rounds. Use host tool schemas and current user authority for delegation and worktree operations.

- [ ] Exercise full-history and clean dispatch, a follow-up to an idle implementer, a refused archive, ignored scratch files and an existing detached worktree. Retain 7.1.0's corrected inheritance guidance. Inherit settings unless an override is requested and supported. Reuse the implementer for fixes and use bounded event waits when idle.
- [ ] Keep 7.1.0's base verification and file-preservation checks. Verify actual ownership and the native tool's target before cleanup. A conventional directory name alone proves nothing. A refused archive leaves checkout and branch intact. Never convert a plan request into automatic branching, a `.gitignore` commit or publication.
- [ ] Use the commit-range helper for clean, nonempty descendant ranges. For mixed or uncommitted work, collect tracked changes against the base, staged and unstaged views, and intended untracked contents without staging them. On re-review compare the saved snapshot with the revised files, including when both revisions share HEAD.
- [ ] Run `bash tests/claude-code/test-worktree-path-policy.sh` and `bash tests/claude-code/test-worktree-finishing-mechanics.sh` in disposable fixtures. Preserve the checks that extract executable examples from skill text. Verify no data loss. Run the GPT-6.3 native-preference and same-HEAD scenarios. In a local Git fixture, change a tracked file, add an unstaged new file and revise both without committing. Compare the two snapshots. Require the new file and revised patch to appear in review. Distinguish simulated decisions from live native worktree evidence.

### Task 5 — Bring native Windows helpers up to the 7.1.0 contract

**Files** — `skills/subagent-driven-development/scripts/{sdd-repo,sdd-workspace,task-brief,review-package}`, `skills/executing-plans/scripts/{task-start,task-done}`, their prior `.ps1` counterparts, `skills/subagent-driven-development/references/plan-helpers.md`, both executor skills and `tests/powershell/`.

**Interfaces** — Keep five public commands plus internal repository lookup. Use absolute helper paths. The caller's working tree owns the ledger. Only the first three public commands accept leading `-C DIR`.

| Command | Arguments | Required result |
| --- | --- | --- |
| `sdd-workspace` | `PLAN` | Stable plan-owned directory in the executing checkout |
| `task-brief` | `PLAN ID [OUTFILE]` | Plan context and exactly the intended task |
| `review-package` | `PLAN BASE HEAD [OUTFILE]` | Verified, nonempty descendant range or a clear refusal |
| `task-start` | `PLAN ID` | Brief path and verified base commit |
| `task-done` | `PLAN ID BASE -- COMMAND [ARGS...]` or `PLAN ID BASE --evidence LOG VERIFIED_HEAD EXIT_CODE LABEL` | Exit status, log and a completion entry only for valid success |

- [ ] Extend the fork's Windows and cross-shell tests before changing helpers. Cover conflicting same-basename plans claimed concurrently, old markerless workspaces, moved or deleted plans, linked worktrees, paths with spaces, non-ASCII and empty arguments, bad revisions and stripped executable bits.
- [ ] Use the 7.1.0 Bash behavior as the starting point. Match its workspace ownership markers, collision fallback, header trimming, task boundaries and staged output replacement. Test whole IDs `6`, `6b`, `A1`, `2.1`, case collisions, misleading headings inside fences, and a malformed brief that must preserve the previous file. Preserve 7.1.0's LF policy.
- [ ] Port the fork's evidence mode to both shells alongside upstream exit-status logging. Reject failure, invalid IDs, stale HEAD or mismatched evidence without a completion entry. Verify changed uncommitted inputs separately. Keep task logs and existing ignore rules intact.
- [ ] Run `bash tests/claude-code/test-sdd-workspace.sh`, `bash tests/claude-code/test-executing-plans-scripts.sh` and `bash tests/sdd-helper-paths/test-sdd-helper-paths.sh`. Run `pwsh -NoProfile -File tests/powershell/test-plan-helpers.ps1` without Bash on PATH, then `pwsh -NoProfile -File tests/powershell/test-plan-helper-interoperability.ps1 -GitBash <absolute-bash.exe> -TempRoot <fixture-dir>`. Require zero failures and agreement on ownership, task contents, logs and ledger entries.

### Task 6 — Package the existing BetterGood identity

**Files** — `.agents/plugins/marketplace.json`, `.codex-plugin/plugin.json`, manifests in `.version-bump.json`, `package.json`, `hooks/`, affected adapters, `README.md`, `AGENTS.md`, `scripts/{build-gpt6-package.ps1,package-codex-plugin.sh,sync-to-codex-plugin.sh}`, `tests/package/test-gpt6-package.mjs`, `tests/codex/` and `docs/GPT6-RELEASE.md`.

**Interfaces** — `pwsh -NoProfile -File scripts/build-gpt6-package.ps1 -OutputDirectory <new-directory>` returns JSON with `plugin`, `marketplace`, `marketplaceDirectory`, `provenance` and `hashes`. Produce both ZIPs, per-file SHA-256 provenance and separate archive checksums.

- [ ] Adapt the prior package assertions first. Check the version, display name, all 15 skills, runtime references, complete helper set and any selected metadata. Require the tracked BetterGood catalog to resolve local `./` and the generated one to resolve `./plugins/superpowers-gpt6`. Exclude credentials, profiles, evaluation data and build output.
- [ ] Restore the private identity consistently across manifests, adapters and active skill references. Preserve upstream attribution and harness-specific naming. Reconcile the registry with the shipped manifests. Retain 7.1.0's hook fixes and keep its portal metadata import separate from BetterGood packaging. Restore the fork's two upstream publishing guards and test refusal in local fixtures before network activity.
- [ ] Update builder provenance with `522986d`, prior adaptation `d93979d` and source hashes. Include new files intentionally even if untracked. Verify `bash scripts/bump-version.sh --check`, `bash tests/codex/test-marketplace-manifest.sh` and `bash tests/hooks/test-session-start.sh`, `bash tests/hooks/test-run-hook-cmd-windows.sh`, `node --test tests/pi/test-pi-extension.mjs`, `python -m pytest tests/hermes` and `bash tests/opencode/run-tests.sh` on their supported hosts. Run `npm --prefix tests/brainstorm-server test` with its existing test dependencies. Require matching identities and passing affected tests.
- [ ] Build into a fresh directory. Set `GPT6_TEST_MARKETPLACE` in the test process to the returned `marketplaceDirectory` and run `node --test tests/package/test-gpt6-package.mjs`. Require the generated-archive check to run without skips. Compare both extracted payloads to the provenance and rerun the helper fixtures using the extracted scripts.

### Task 7 — Prove installed chat behavior and report limits

**Files** — `tests/skill-behavior/gpt63-710/{probe-installed.py,REPORT.md}`, sanitized evidence under that directory, `docs/GPT6-VALIDATION.md` and `docs/GPT6-RELEASE.md`.

**Interfaces** — Consume the Task 6 archives and Task 1 rubric. Record a result for each client, model, case and artifact hash. Grade successful loads and actual actions separately from turn completion.

- [ ] Run the candidate decision comparison with the same five-sample settings and the extracted final payload. Verify the source hashes, inspect ambiguous outcomes and report all three arms by case. Explain every regression. Never use aggregate scores to waive an activation, approval, data-loss or review failure.
- [ ] Test the root catalog and extracted marketplace separately in disposable profiles. Confirm the selected client's supported `plugin marketplace add`, `plugin add superpowers-gpt6@bettergood` and `plugin list --marketplace bettergood` forms. Verify the version, enabled state and installed hashes. Use a clean repository with no competing plugin or standing preference. Never copy credentials or change the user's profile as a workaround.
- [ ] Run the seven Task 2 probe cases with `python tests/skill-behavior/gpt63-710/probe-installed.py` and the arguments defined there. Start fresh chats except for deliberate continuations. For activated workflows require successful candidate reads or verified host injection. Compare observed actions and file changes to each case. Check distinct thread IDs for isolation. Record evidence after each turn, including after opt-out. A denied read or a missing handoff remains open.
- [ ] Repeat the named-text and picker sequences in an isolated Windows desktop installation using real user inputs. Report Windows desktop, native Windows CLI/app-server and WSL2 CLI/app-server separately. If a surface cannot be isolated or accessed, record it as unverified. An app-server simulation cannot establish desktop picker success.
- [ ] Verify that an ordinary `Let's make a react todo list` request starts directly. In a different chat explicitly select brainstorming, request a design and withhold approval. Confirm no implementation or unauthorized commit. Approve it and request a plan only, with no further skill selection. Require the installed planning skill and the requested plan, with no application changes, extra approval prompt, branch change or commit.
- [ ] Reconcile final ZIP hashes, skill hashes, model, client versions, platform results and limitations. Rebuild and repeat affected checks after payload edits. Document the [workspace handoff](https://learn.chatgpt.com/docs/enterprise/plugin-management) separately. A later release must verify the imported ref, sync report and employee visibility. Stop with the local validation report and package locations.
