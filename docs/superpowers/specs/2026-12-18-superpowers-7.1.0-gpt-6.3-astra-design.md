# BetterGood Superpowers 7.1.0 for GPT-6.3 Astra

**Scope** — Design and implementation planning on `7.1.0-gpt6.3`. Implementation and distribution are separate decisions.

## Outcome

A developer can start a chat with an ordinary coding request and work directly. Once they explicitly choose a Superpowers skill, the assistant uses the relevant Superpowers workflows throughout that chat without asking them to select a skill again. They can turn Superpowers off at any time. A different chat starts with it off, even in the same repository.

Keep the existing BetterGood plugin identity and the improvements in [Superpowers 7.1.0](https://github.com/obra/superpowers/commit/522986dabe61efd8bee711a6ffe30df679cf6195). Assess this release on GPT-6.3 Astra while leaving the runtime model and effort up to the host and the user.

## Approaches

| Approach | Benefit | Cost or risk |
| --- | --- | --- |
| Use stock 7.1.0 with explicit-only metadata | Small maintenance burden | A static discovery policy alone cannot express a change after the first request. Upstream still prescribes more verification and Git operations than BetterGood wants. |
| Reapply the entire 7.0.2 fork | Reuses previously tested behavior | The old fork and 7.1.0 both changed 58 paths relative to their shared base. Replaying the patch risks losing new fixes and keeps the old activation rules. |
| Start with 7.1.0 and port the missing BetterGood behavior | Keeps upstream improvements and isolates the changes we must maintain | Requires matching the PowerShell helpers to the new Bash behavior and testing the whole conversation. |

Use the third approach, with the chat-wide activation rule requested for this release. The implementation details below are proposed engineering choices. The acceptance examples define the behavior to preserve.

## One selection per chat

Count a picker selection, a recognized `$skill` mention, or a direct user request naming a Superpowers skill as explicit selection. “Use Superpowers debugging” activates `systematic-debugging`. “Debug this” alone does not. Look for a request to use the skill. A matching word alone is insufficient.

| What happens | Expected response | State afterward |
| --- | --- | --- |
| New chat. “Debug this failing test.” | Investigate normally. No Superpowers workflow, offer or handoff. | Off |
| In a separate fresh chat, “Use Superpowers debugging to diagnose this failure.” | Activate the installed `systematic-debugging` skill from the direct request. | On |
| In another fresh chat, the user selects `superpowers-gpt6:systematic-debugging` in the picker or with a recognized `$` mention. | Use that same installed skill. | On |
| Later, “Review the patch,” with no skill selection. | Apply the relevant review skill within the requested scope. No second opt-in. | On |
| “Skip TDD for this one.” | Honor that exception for this task and preserve the rest of the chat preference. | On |
| “Stop using Superpowers.” | Stop routing immediately, including pending transitions. Respect any independent limits on the work. | Off |
| “Use Superpowers debugging again.” | Reactivate the debugger and resume relevant workflows. | On |
| A second chat opens in the same project. | Start independently. No inherited activation from the other chat. | Off |

Mentioning a skill as the subject of a question, quoting a transcript, reading project files or seeing an assistant suggestion does not establish user selection. A request for one specific skill **only** takes the narrower scope the user gave it. A more recent user instruction overrides any earlier one in that chat. Test both directions of the preference after compaction, including an explicit stop followed by an ordinary request.

## How to implement the rule

Use the user's most recent applicable instruction in the current conversation as the source of truth. Apply the same short entry rule to all 15 skills, including direct entry through debugging or review. A request can start anywhere in the plugin. Keep common routing in `skills/using-superpowers/SKILL.md` and give each entry point enough information to honor the rule even when that file has never loaded. Use the relevant skill for the current task. An unrelated question can be answered normally while the chat remains active. A delegated worker follows the scoped assignment.

[Codex skill metadata](https://learn.chatgpt.com/docs/build-skills#optional-metadata) controls discovery. Keep skills discoverable so direct named requests and later handoffs can work. Setting `policy.allow_implicit_invocation: false` everywhere disables implicit matching and puts direct plain-text requests at risk. The [CLI catalog change](https://github.com/openai/codex/pull/65812) makes description-only routing unreliable. Check the request before doing anything specific to the workflow, including announcements and offers. A skill being shown to the model or inspected for relevance is never itself an opt-in. A static explicit-only variant is useful as a comparison in a disposable test, with no change to personal configuration. No global toggle, repository marker, background service or new startup hook.

Keep the latest activation or stop instruction and its scope in the conversation when summarizing. [Compaction](https://learn.chatgpt.com/docs/developer-commands?surface=cli#keep-transcripts-lean-with-compact) can replace earlier turns with a summary. Test the same chat across compaction and resume. If the client loses that evidence, do not infer consent from files or other chats. Record a failed continuity check and investigate before claiming support.

## Boundaries inside an active chat

- Workflow selection changes how the assistant helps. It grants no new authority to implement a design, delegate work, create a worktree, commit, push, publish, or delete anything. Honor the user's actual instructions and host permissions. Keep the plan-only and design-only stopping points.
- Keep 7.1.0's simpler path for clear work, fewer redundant questions and file preservation. Resolve a material design choice with the user. Continue independent authorized work while an answer is pending. Never treat opting out of a workflow as approval to implement.
- Run mandatory checks and checks justified by the change. Inspect existing evidence against the exact inputs and environment, rerun affected checks after changes and distinguish focused results from suite status. Retain test-first behavior for behavior changes and pressure tests for skill changes.
- Use the available Codex tools. Preserve uncommitted and ignored work, base changes on the intended revision and respect refusal by a managed worktree tool. Review the actual candidate including intended new files. Retain a snapshot for each fix round.
- Keep native PowerShell 7 and Bash plan helpers interoperable. Preserve the BetterGood catalog, `superpowers-gpt6@bettergood`, existing skill names, namespace and zero-dependency runtime. The proposed package version is `7.1.0-gpt6.1`, the first BetterGood build of 7.1.0. The branch name identifies the target model.

## Evidence and handoff

Follow [OpenAI's GPT-6.3 guidance](https://developers.openai.com/api/docs/guides/latest-model/gpt-6.3-astra.md#prompting-best-practices) by changing instructions selectively and comparing equivalent tasks under the same settings. Compare no guidance, stock 7.1.0 and the candidate. Use scenario scores to diagnose decisions and installed multi-turn tests to prove discovery and continuity. Treat the Windows desktop app as the primary user experience. Check native Windows CLI/app-server and WSL2 CLI/app-server independently. Record an unavailable desktop test as unverified even when both CLI tests pass. Earlier [GPT-6.2 results](https://github.com/korggy/superpowers-gpt6/blob/d93979d196ef78a15d60a2afc356f4a00555cb56/docs/GPT6-VALIDATION.md) describe a different model and package.

Leave the exact wording, internal helper factoring and fixture layout to the implementer. A client limitation, a refused read or a missing handoff remains an open result. Keep validation local and identify any platform or client version still unverified. No active-profile edits, marketplace changes, upstream contribution or publication are part of this design.
