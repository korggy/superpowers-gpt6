# The Fix Loop

Part of superpowers-gpt6:subagent-driven-development. The task review reported
spec ❌, a Critical or Important finding, or a ⚠️ item you confirmed as a real
gap.

Before the loop starts, two routes leave it immediately:

- Record Minor findings in the progress ledger as you go
  (`Task <N>: minor (deferred): <one-liner>`), and point the final
  whole-branch review at that list so it can triage which must be fixed
  before merge. A roll-up nobody reads is a silent discard. Minor findings
  never enter the loop.
- A finding labeled plan-mandated — or any finding that conflicts with
  what the plan's text requires — is yours to rule on: weigh the finding
  against the plan text, decide with the spec as the binding authority, and
  ledger the ruling before you act on it. Do not dismiss the finding because
  the plan mandates it, and do not dispatch a fix that contradicts the plan
  without a recorded ruling.

For authorized fixes, use at most five rounds per task. Preserve all
required review gates and the task's approval boundaries.

**Before each round**, keep the reviewed snapshot unchanged. Follow
[review-snapshot.md](review-snapshot.md). Save scoped tracked changes,
staged and unstaged views, intended new-file contents and hashes before
the implementer changes anything. Exclude unrelated work.

**Rounds 1–3** — Resume the same implementer with the open findings
verbatim, the brief, authorization limits and report path. In Codex use
`followup_task` where supported. `send_message` cannot wake an idle agent.
Only replace an unavailable implementer within delegated scope.

**Rounds 4–5** — If repeated failures warrant fresh context, give the
replacement the same inputs plus what was tried. Inherit settings unless
an override was requested and supported. Follow [Codex tool contracts](../../using-superpowers/references/codex-tools.md).

**Every round** — The implementer fixes and verifies the affected artifact
with meaningful tests for behavior in TDD scope, static validation for
static artifacts and behavior evaluations for skill instructions. Require
applicable mandatory checks. Append method, covered state, commands or
inspections, results and evidence paths to the report. Inspect that
evidence against the revised candidate.

**Scoped re-review** — Capture the revised snapshot. Directly compare it
with the previous reviewed snapshot, including intended new files, even
when both HEADs are identical. A new diff against BASE alone is insufficient.
Use the commit helper only if both endpoints are clean commits and the
range is nonempty and descendant. Never stage or commit for review.

Dispatch [re-review-prompt.md](../re-review-prompt.md) with findings,
brief, updated report, both snapshot identities and the actual fix diff.
Require ADDRESSED or NOT ADDRESSED per finding. Add new Critical or
Important breakage in the fix diff to open findings. Record out-of-scope
observations as deferred minors. They never extend the loop.

**After each round** append to the ledger
`Task <N>: fix round <R>/5 (<X> addressed, <Y> open — <finding one-liners>, <before> → <after>, <evidence paths>)`.
Use the revised snapshot as the next round's starting point.

**The breaker.** When round 5's re-review still leaves findings open, stop
dispatching. Adjudicate each open finding yourself — you hold the plan and
the cross-task context the reviewer lacks:

- **The reviewer is wrong, or the point is contestable:** park it —
  `Task <N>: parked — <finding> — Ruling: <why the code stands>`. The final
  review sees both sides.
- **Real, but nothing downstream builds on it:** park it the same way, with
  a ruling that says it's real and deferred.
- **Real and load-bearing** — a later task builds on it, or it reveals a
  plan defect: rule on the smallest change that unblocks the dependent work,
  ledger it as `Task <N>: Ruling: <finding> — <what you decided and why>`,
  and carry it into the next task's dispatch. Parking a structural failure
  silently lets every dependent task build on it. Stop only when the defect
  leaves every path forward a guess.

Adjudicate only at the cap. Adjudicating earlier to end a loop is
pre-judging with a different name. Every adjudication is a ledger entry —
a silent discard is forbidden.
