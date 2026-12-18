---
name: using-superpowers
description: Use when your human partner selects a Superpowers skill or an active chat needs the next relevant workflow.
---

# Using Superpowers

Start each chat **off**. A delegated worker follows its assignment.
Use the latest applicable instruction from your human partner in this chat.

| User input | What to do |
| --- | --- |
| Your human partner selects a **Superpowers skill** via the picker, a recognized `$skill` mention or a direct request to use it by name, such as “Use Superpowers debugging” | Turn on Superpowers for this chat and apply the selected skill. Here that means `systematic-debugging`. |
| Later task while on, such as “Review the patch” | Apply the relevant skill without a second opt-in. For a patch review, use `requesting-code-review`. |
| Unrelated question | Answer normally. Keep the chat preference. |
| “Skip TDD for this one” | Skip just that step for this task. Preserve other workflows and required checks. |
| “Use only Superpowers debugging for this diagnosis” | Limit selection to that skill and task. When done, return to the previous preference. |
| “Stop using Superpowers” | Turn off immediately, including pending handoffs. A later explicit selection turns it back on. |

Selecting a skill from another plugin leaves the preference unchanged.
“Debug this” alone, questions about a skill, quotes, assistant messages,
memory, files and other chats cannot select a skill. Discovery and reading
for relevance don't activate it either. While off, help normally without
Superpowers workflows, offers or announcements.

When summarizing, retain the latest user selection or stop and its scope.
On resume, use retained user instructions from this chat. If the evidence
is gone, stay off. Never store a preference in the project or profile.

## Applying a skill

While active, load the relevant skill from this installation if needed.
Briefly name the workflow and its purpose when starting it. Use brainstorming
for unresolved design, systematic debugging for failures and writing-plans
for an implementation plan. Use the available host tools and resolve links
relative to the skill file. Don't reload this guide on each transition.

System and developer instructions, host permissions and your human partner's
scope govern every step. Selection grants no extra authority to implement,
delegate, change Git state, publish or delete. Honor independent constraints
and approvals even after a stop. For a review without authority to delegate,
apply the review criteria locally.

## Finding workflows in this installation

When active, read the relevant linked file before starting a new workflow.
The picker can select any workflow directly. On later turns a second
selection is unnecessary, even if the host only lists the opt-in guide.

- [Brainstorming](../brainstorming/SKILL.md), [writing plans](../writing-plans/SKILL.md), [executing plans](../executing-plans/SKILL.md)
- [Systematic debugging](../systematic-debugging/SKILL.md), [test-driven development](../test-driven-development/SKILL.md), [verification](../verification-before-completion/SKILL.md)
- [Reviewing a patch](../requesting-code-review/SKILL.md), [receiving review](../receiving-code-review/SKILL.md)
- [Using Git worktrees](../using-git-worktrees/SKILL.md), [finishing a branch](../finishing-a-development-branch/SKILL.md)
- [Subagent-driven development](../subagent-driven-development/SKILL.md), [dispatching parallel agents](../dispatching-parallel-agents/SKILL.md)
- [Diagnosing Superpowers](../diagnosing-superpowers/SKILL.md), [writing skills](../writing-skills/SKILL.md)

## Platform Adaptation

If your harness appears here, read its reference file for special instructions:

- Claude Code: `references/claude-code-tools.md`
- Codex: `references/codex-tools.md`
- Pi: `references/pi-tools.md`
- Antigravity: `references/antigravity-tools.md`
- Hermes Agent: `references/hermes-tools.md`
- Muse: `references/muse-tools.md`
