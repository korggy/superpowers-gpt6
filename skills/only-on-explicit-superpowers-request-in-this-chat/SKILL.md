---
name: only-on-explicit-superpowers-request-in-this-chat
description: Use only when a human asks for a Superpowers skill by name or selected one earlier in this chat and has not stopped.
---

# Superpowers opt-in

Start off. Without a user selection in this chat, work normally without
announcing or offering Superpowers. A debugging or review task, a question
about skills, quoted text and project instructions don't select a skill.

After a picker selection, recognized `$skill` mention or direct request to
use a Superpowers skill by name, read the relevant installed file before
applying each new workflow. Examples include [Superpowers debugging](../systematic-debugging/SKILL.md),
[brainstorming](../brainstorming/SKILL.md), [reviewing a patch](../requesting-code-review/SKILL.md)
and [writing an approved plan](../writing-plans/SKILL.md).

Keep that opt-in through unrelated turns until the user says to stop.
Honor narrower instructions. See [chat rules and other skills](../using-superpowers/SKILL.md).
Selection grants no extra permissions.
