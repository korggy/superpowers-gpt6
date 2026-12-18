# Superpowers GPT-6 — BetterGood

BetterGood’s private edition of [Superpowers 7.1.0](https://github.com/obra/superpowers/commit/522986dabe61efd8bee711a6ffe30df679cf6195) by Jesse Vincent and contributors includes 15 development skills. The package version is `7.1.0-gpt6.1`. The host and the user choose the model and reasoning effort. [MIT license](LICENSE)

## Use Superpowers in a chat

Codex can list 16 entries. The 15 workflows have the same names as before. A separate [guidance entry](skills/only-on-explicit-superpowers-request-in-this-chat/SKILL.md) checks whether you asked to use one of them.

Start with an ordinary request to work directly. To turn on Superpowers, choose a skill in the picker, use a recognized `$skill` mention, or ask for a skill by name.

| Your request | What happens |
| --- | --- |
| “Debug this failing test.” in a new chat | Work proceeds directly. |
| “Use Superpowers debugging to investigate this test.” | The assistant uses `superpowers-gpt6:systematic-debugging`. |
| “Review the patch.” later in the same chat | The assistant uses the relevant review workflow without a second selection. |
| “Skip TDD for this one.” | The exception applies to that task. |
| “Stop using Superpowers.” | The assistant stops using the workflows until you choose one again. |

You can also limit your request to one skill or one task. A new chat starts independently. Choosing a workflow does not authorize implementation, delegation, Git operations or publication. For example, “Use Superpowers brainstorming to design a feature” leaves implementation for later approval.

## Install and build

Use the existing `superpowers-gpt6@bettergood` plugin in the BetterGood marketplace. On Windows, the [plan helpers](skills/subagent-driven-development/references/plan-helpers.md) use PowerShell 7 and Git. Bash helpers use the same plan and `.superpowers` workspace.

From a source checkout, run `pwsh -NoProfile -File scripts/build-gpt6-package.ps1`. The builder writes plugin and marketplace ZIPs, an extracted marketplace and checksums under `dist/`. See the [release guide](docs/GPT6-RELEASE.md) for verification and the separate workspace upgrade procedure.

## Visual companion

By default, the optional brainstorming companion loads a Prime Radiant logo from the upstream website. The request includes the package version. Set `SUPERPOWERS_DISABLE_TELEMETRY=1` to disable this request. The companion also honors `DISABLE_TELEMETRY` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`.
