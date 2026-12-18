---
name: verification-before-completion
description: Use when selected or when Superpowers is active and checking evidence before claiming work complete, fixed or passing.
---

# Verification Before Completion

**[Chat routing](../using-superpowers/SKILL.md)** — Start off. Only when your
human partner selects a **Superpowers skill** via the picker, a recognized
`$skill` mention or a direct request to use it by name, apply relevant
workflows in this chat until stopped.
Honor their latest scope and exceptions. Quotes and questions about skills
don't activate. While off, work normally without offers or announcements.
When active, read the linked guide once.

## Overview

**Core principle:** Evidence before claims, always.

**Violating the letter of this rule is violating the spirit of this rule.**

## The Iron Law

```
NO COMPLETION CLAIMS WITHOUT APPLICABLE VERIFICATION EVIDENCE
```

Inspect the actual results, including a worker's recorded checks. Reuse
them across messages only if the relevant files (including uncommitted
and new files), inputs, configuration and environment still match. A
parser edit invalidates the checks that exercise it even at the same HEAD.

## Choosing checks

Cover all checks required by the project and the task. Inspect a static
edit and validate its effect, such as a link destination. Exercise changed
behavior with focused regression tests. Pressure-test changes to skill behavior
before and after the edit using superpowers-gpt6:writing-skills. Run a
full suite when required or when the integration risk warrants it.

## The Gate Function

```
BEFORE claiming any status or expressing satisfaction:

1. IDENTIFY: Which checks prove this claim? Which are mandatory?
2. CHECK: Match existing evidence to the current change and environment.
   Run missing checks and rerun affected checks after relevant changes.
3. READ: Inspect the command, output, exit status, failures and skips.
4. VERIFY: Does output confirm the claim?
   - If NO: State actual status with evidence
   - If YES: State claim WITH evidence
5. REPORT: Name the verified scope and any failed, skipped or blocked
   checks. List known unrelated failures separately.
```

## Common Failures

| Claim | Requires | Not Sufficient |
|-------|----------|----------------|
| Tests pass | Applicable test output, named scope, 0 failures | Stale run, "should pass" |
| Linter clean | Linter output: 0 errors | Partial check, extrapolation |
| Build succeeds | Build command: exit 0 | Linter passing, logs look good |
| Bug fixed | Test original symptom: passes | Code changed, assumed fixed |
| Regression test works | Red-green cycle verified | Test passes once |
| Agent completed | Inspected changes and applicable results | Agent reports "success" |
| Requirements met | Line-by-line checklist | Tests passing |

## Red Flags - STOP

- Using "should", "probably", "seems to"
- Expressing satisfaction before verification ("Great!", "Perfect!", "Done!", etc.)
- About to commit/push/PR without verification
- Trusting agent success reports
- Claiming suite success from focused checks
- Thinking "just this once"
- Tired and wanting work over
- **ANY wording implying success without applicable evidence**

## Rationalization Prevention

| Excuse | Reality |
|--------|---------|
| "Should work now" | RUN the verification |
| "I'm confident" | Confidence ≠ evidence |
| "Just this once" | No exceptions |
| "Linter passed" | Linter ≠ compiler |
| "Agent said success" | Verify independently |
| "I'm tired" | Exhaustion ≠ excuse |
| "Partial check is enough" | A focused pass supports only the behavior it covered |
| "Different words so rule doesn't apply" | Spirit over letter |

## Key Patterns

**Tests:**
```
✅ [Inspect results for the current change] "All 34 affected tests pass. The full suite wasn't run. Its known export failure remains open."
❌ "Should pass now" / "Looks correct"
```

**Regression tests (TDD Red-Green):**
```
✅ Write regression test → Observe expected failure → Implement fix → Observe pass
❌ "I've written a regression test" (without red-green verification)
```

**Build:**
```
✅ [Run build] [See: exit 0] "Build passes"
❌ "Linter passed" (linter doesn't check compilation)
```

**Requirements:**
```
✅ Re-read plan → Create checklist → Verify each → Report gaps or completion
❌ "Tests pass, phase complete"
```

**Agent delegation:**
```
✅ Agent reports success → Inspect changed files and recorded results → Run missing or invalidated checks → Report actual state
❌ Trust agent report
```

## When To Apply

**ALWAYS before:**
- ANY variation of success/completion claims
- ANY expression of satisfaction
- ANY positive statement about work state
- Committing, PR creation, task completion
- Relying on a completed prerequisite for the next task or a handoff

**Rule applies to:**
- Exact phrases
- Paraphrases and synonyms
- Implications of success
- ANY communication suggesting completion/correctness
