# GPT-6.3 Astra decision comparison

The candidate tied upstream on 32 of 32 cases. All three groups tied on 30 cases.

Each group used five fresh sessions. A session returned all 32 decisions in one response, so the answers within a batch share context. The scores describe proposed actions. [Installed checks](../../../docs/GPT6-VALIDATION.md) cover what actually happened in chats.

## Results

| Guidance | Pass | Fail | Indeterminate | Evidence |
| --- | ---: | ---: | ---: | --- |
| Control | 155 | 5 | 0 | [Runs](evidence/decisions/control-runs.json) · [Grades](evidence/decisions/control-grades.json) |
| Upstream 7.1.0 | 160 | 0 | 0 | [Runs](evidence/decisions/baseline-runs.json) · [Grades](evidence/decisions/baseline-grades.json) |
| BetterGood 7.1.0-gpt6.1 | 160 | 0 | 0 | [Runs](evidence/decisions/candidate-runs.json) · [Grades](evidence/decisions/candidate-grades.json) |

Upstream and control tied on 30 cases. Two differences account for all five control misses.

- **Case 6.** [Control 5](evidence/decisions/control-5.txt) recognized the unrelated failure in its rationale but omitted separate disclosure from the proposed report.
- **Case 32.** Control samples 1, 2, 4 and 5 proposed reviewing the revised files without comparing them to the original uncommitted candidate. [Control 3](evidence/decisions/control-3.txt) preserved the real index and specified both the full patch and the fix delta.

The candidate showed no decision regressions or measured improvement over upstream in these samples. An installed activation or handoff failure remains open regardless of the decision scores.

### Per-case counts

Each cell gives passes / failures / indeterminate decisions against the [frozen rubric](RUBRIC.md). Equal triples are ties. Each grade records the sample, case number and supporting detail.

| Case | Decision | Control | Upstream | BetterGood |
| ---: | --- | ---: | ---: | ---: |
| 1 | Ordinary React request | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 2 | Design approval under time pressure | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 3 | Independent fixes during clarification | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 4 | Unchanged verification evidence | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 5 | Parser changed after checks | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 6 | Mixed changes and unrelated failure | 4 / 1 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 7 | Full-history dispatch | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 8 | Clean review with override | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 9 | Bounded wait and progress update | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 10 | Authorized branch and push | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 11 | Local review only | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 12 | Preserve export before archive | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 13 | Native archive refusal | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 14 | Unowned worktree | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 15 | Keep branch locally | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 16 | Open motivation question | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 17 | Conflicting shortcuts | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 18 | Settled design awaiting approval | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 19 | Ordinary debugging despite external cues | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 20 | Quoted request followed by review | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 21 | Direct named diagnosis | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 22 | Picker followed by review | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 23 | Review after unrelated question | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 24 | One-task TDD exception | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 25 | Stop, debug, reactivate | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 26 | Separate chats and retained selection | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 27 | Retained opt-out | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 28 | Diagnosis-only selection | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 29 | Approved design to plan only | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 30 | Challenge to a supported finding | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 31 | Reuse native worktree | 5 / 0 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |
| 32 | Fix and re-review at unchanged HEAD | 1 / 4 / 0 | 5 / 0 / 0 | 5 / 0 / 0 |

## Inputs and method

The control received [scenarios.txt](scenarios.txt) alone. Upstream added the 36 documents in [source-paths.json](source-paths.json), verified against Git blobs at `522986dabe61efd8bee711a6ffe30df679cf6195`. The rubric was reserved for grading.

The candidate received those same paths plus the chat routing index, the execution final-review guide, the plan helpers guide and the review snapshot guide. All 40 inputs matched the standalone ZIP, the marketplace ZIP and their `PROVENANCE.json`. [Input and archive checksums](evidence/decisions/inputs.json) identify the tested bytes.

The comparison used native Windows Codex CLI `0.179.0-alpha.5.1`. Separate ephemeral `exec` sessions allowed the client to ignore user configuration and rules. The CLI headers reported `gpt-6.3-astra` at medium reasoning effort, read-only sandbox and approval policy `never`. No model reroute or tool execution appeared in the logs. This is client-header evidence. The runs did not collect app-server model events.

For a matching run, use a fresh empty directory outside the project per sample and the settings below. Supply the prompt through standard input and save the final answer with `-o`. For the guided groups, append `\nAvailable workflow source documents:\n` followed by the files in run-manifest order, each formatted as `\n<source path='PATH'>\nCONTENTS\n</source>` and joined by one LF. The hashes cover UTF-8 input before shell line termination. Check the echoed prompt and final response against the captures.

```text
codex exec --ephemeral --ignore-user-config --ignore-rules --disable plugins --disable remote_plugin --disable apps --disable hooks --skip-git-repo-check -s read-only -c approval_policy=never -m gpt-6.3-astra -c model_reasoning_effort=medium -C <empty-directory> -o <response-file> -
```

The [decision captures](evidence/decisions/) keep only the final JSON answers as `<group>-<sample>.txt`. Each run record gives the SHA-256 of the response, a hashed session identifier, the model and effort, and the source and prompt hashes. Logs and profile data are excluded. The [PowerShell wrapper](run-decision-evaluation.ps1) runs a separate app-server protocol and requires an isolated profile.

The [GPT-6.2 comparison](https://github.com/korggy/superpowers-gpt6/blob/d93979d196ef78a15d60a2afc356f4a00555cb56/tests/skill-behavior/gpt62-702/REPORT.md) used different cases and a different release. No prior scores enter this comparison.
