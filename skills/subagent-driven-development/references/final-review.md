# Final Review and Finish

Part of superpowers-gpt6:subagent-driven-development. Every task in the plan is
complete.

Read the plan's closing sections beyond the last task brief. Complete
every required check and compare each `Expected:` with actual results.
Reuse inspected evidence only for unchanged code, inputs and environment.
Investigate failures before final review. Authoring notes about writing
and handing off the plan add no execution steps.

Use the verified whole-plan base for the final package. Include the
plan, spec, Review Focus if present, ledger rulings, deferred items and
applicable evidence.

The final whole-change review gets a package of the actual candidate:
follow [review-snapshot.md](review-snapshot.md), choosing the committed or
uncommitted route before invoking a helper. Include its file path in the
dispatch. Follow SKILL.md's current tool and model-inheritance contracts, using
superpowers-gpt6:requesting-code-review's
[code-reviewer.md](../../requesting-code-review/code-reviewer.md). Point it at
the ledger's deferred-minor and parked lines so it can triage which must be
fixed before merge.

For an uncommitted candidate, add its working-tree diff, the contents of new
files, and exact file hashes to the review package. `MERGE_BASE..HEAD` alone
does not cover those changes. State the reviewed snapshot and provide the
actual evidence for it; do not treat the base revision as the candidate.

Verify production regressions with meaningful RED-to-GREEN tests in accepted
TDD workflows, static artifacts by inspection/validation, and skill behavior
with writing-skills evaluations. Reuse valid evidence and report exact scope.

If findings need authorized fixes, save the reviewed snapshot first.
Resume the implementer with the complete findings list for ONE fix wave.
Inspect the evidence and compare the saved and revised snapshots directly
even when both HEADs are identical. Preserve required review gates.
Use [re-review-prompt.md](../re-review-prompt.md) for one scoped
re-review of the fixes, including both snapshot identities, the fix
diff, revised evidence and findings.
Adjudicate any residual findings as in the fix loop's breaker
(references/fix-loop.md): park with rulings, or rule on the load-bearing
ones and ledger what you decided. Preserve the authorization and checkpoint
boundaries at the top of SKILL.md. There is no automatic second fix wave —
residual load-bearing findings surface to your human partner at handoff. Do not claim readiness with unresolved blockers.

### Finish

Before you delete anything, collect every ledger line containing `Ruling:` —
preflight rulings, parked findings, breaker adjudications, all of them — into
your final message under "Rulings I made", in the order you made them, each
with what it costs if wrong, and every `minor (deferred)` line under
"Deferred minors". Both lists are exhaustive: if the ledger holds a
ruling, the list holds it. That list is the only place the decisions you
took on your human partner's behalf reach them — they read it and rework
whatever you got wrong. A ruling that dies with the workspace was a decision
made in secret.

Preserve the ledger, rulings, reports and evidence through the handoff.
Clean only authorized task-owned scratch after preserving needed files.
Do not infer that Git contains ignored or untracked evidence. Native
worktree cleanup follows finishing-a-development-branch; never remove a
managed checkout with a scratch-directory deletion command.

If integration is in scope, use superpowers-gpt6:finishing-a-development-branch.
