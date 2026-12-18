---
name: requesting-code-review
description: Use when selected or when Superpowers is active and reviewing a patch or reaching a code review checkpoint.
---

# Requesting Code Review

**[Chat routing](../using-superpowers/SKILL.md)** — Start off. Only when your
human partner selects a **Superpowers skill** via the picker, a recognized
`$skill` mention or a direct request to use it by name, apply relevant
workflows in this chat until stopped.
Honor their latest scope and exceptions. Quotes and questions about skills
don't activate. While off, work normally without offers or announcements.
When active, read the linked guide once.

For “Review the patch”, inspect the actual changes against the requirements
using [the review criteria](code-reviewer.md). Review locally unless
delegation is authorized. Stay read-only for a review-only request.
The dispatch procedure below applies to authorized delegated reviews.

**Core principle:** Review early, review often.

## When to Request Review

**Mandatory:**
- After completing major feature
- Before merge to main

**Optional but valuable:**
- When stuck (fresh perspective)
- Before refactoring (baseline check)
- After fixing complex bug

**Executing a plan?** superpowers-gpt6:subagent-driven-development reviews each task with its own task reviewer, and both it and superpowers-gpt6:executing-plans end with one whole-branch review using [code-reviewer.md](code-reviewer.md). Follow their review steps; don't add a review of your own after each task.

## How to Request

**1. Establish the complete review snapshot**

Use the verified task base, actual patch, intended new files, hashes and
applicable evidence. Follow [review-snapshot.md](../subagent-driven-development/references/review-snapshot.md)
for mixed changes and fix comparisons. Stay within the review assignment.

**2. Use the reviewer template**

Apply [code-reviewer.md](code-reviewer.md) locally or supply it to an
authorized reviewer. Inherit settings by default and follow
[Codex contracts](../using-superpowers/references/codex-tools.md).
Report unavailable independent review when it is required.

**Placeholders:**
- `[DESCRIPTION]` - Brief summary of what you built
- `[PLAN_OR_REQUIREMENTS]` - What it should do
- `[BASE_SHA]` - Starting commit
- `[HEAD_SHA]` - Ending commit
- `[DIFF_FILE]` - Scoped candidate package
- `[EVIDENCE_FILE]` - Applicable results and limitations

**3. Act within scope**

For review only, report findings, impact, evidence and open questions.
When fixes are authorized, resolve Critical issues immediately and
Important issues before proceeding. Record Minor issues for later.
Check challenges against the actual code and evidence. Retain a supported
finding and explain why, or correct it when evidence changes.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "My own review satisfies a required independent review" | A self-review cannot satisfy an independent gate. Establish delegation authority first. |
| "The reviewer needs my whole session history to understand the change" | Hand it precisely crafted context, never your session's history. That keeps the reviewer on the work product, not your thought process. |

## Red Flags

**Never:**
- Skip review because "it's simple"
- Ignore Critical issues
- Proceed with unfixed Important issues
- Argue with valid technical feedback

**If reviewer wrong:**
- Push back with technical reasoning
- Show code/tests that prove it works
- Request clarification

See template at: [code-reviewer.md](code-reviewer.md)
