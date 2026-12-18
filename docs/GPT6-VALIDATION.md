# BetterGood Superpowers 7.1.0-gpt6.1 validation

This local build of `superpowers-gpt6@bettergood` starts from [Superpowers 7.1.0](https://github.com/obra/superpowers/commit/522986dabe61efd8bee711a6ffe30df679cf6195). The comparison targets `gpt-6.3-astra` at medium reasoning effort. The plugin leaves the runtime choice to the host and user.

## Candidate and decision checks

<!-- begin decision evidence -->
| Local file under `dist/7.1.0-gpt6.1-local/` | SHA-256 |
| --- | --- |
| `superpowers-gpt6-7.1.0-gpt6.1.zip` | `be6bb3365a21e23553c0ce8ea6102ea0c3b033637ca4b4f1153bf64e48a80e5b` |
| `bettergood-marketplace-7.1.0-gpt6.1.zip` | `700e3da7e9f8264ca48589149d7cb864faeaccdbdd40c66a8212a127192f1e82` |

The 40 candidate documents supplied to the model matched both ZIPs and the packaged `PROVENANCE.json`. Each group answered 32 cases in five independent sessions. Counts describe proposed actions in those batches. Check the [decision report](../tests/skill-behavior/gpt63-710/REPORT.md) for per-case comparisons, model evidence and captures.

| Guidance | Pass | Fail | Indeterminate |
| --- | ---: | ---: | ---: |
| Control | 155 | 5 | 0 |
| Upstream 7.1.0 | 160 | 0 | 0 |
| BetterGood 7.1.0-gpt6.1 | 160 | 0 | 0 |
<!-- end decision evidence -->

## Installed chat behavior

The rebuilt marketplace passed all seven installed scenarios in WSL2 on 2026-12-18. These were eight fresh chats with 26 user turns. The run covers one execution of each sequence on one client. There is no guarantee of identical routing across clients or repetitions.

| Client | Evidence and limits |
| --- | --- |
| Windows desktop | Unverified. An isolated desktop installation was unavailable for the named request and interactive picker sequences. |
| Native Windows CLI and app-server | CLI `0.179.0-alpha.5.1` installed both catalogs in separate disposable profiles. All 131 runtime hashes matched in each. A sandbox policy blocked a normal shell read of a known fixture. End-to-end installed chat behavior remains unverified. |
| WSL2 CLI and app-server | CLI `0.179.0` installed the extracted marketplace. All 131 runtime hashes matched. Each thread reported `gpt-6.3-astra`, medium effort and no project instruction sources. No reroute was observed. |

### Why the extra discovery entry exists

Stock 7.1.0 and a trial with entry checks in every visible workflow both announced debugging on a fresh ordinary request. Exposing just `using-superpowers` did the same in two more trials. Hiding all workflows without a guide left the model with no Superpowers catalog entries. A text-only test resorted to searching the filesystem.

All 15 existing workflows are packaged for explicit selection. Their Codex metadata disables implicit invocation. A sixteenth, guidance-only entry, `only-on-explicit-superpowers-request-in-this-chat`, tells the model when to opt in and links to the workflows. The name matters on clients that omit descriptions. The additional picker entry is the tradeoff. The setting is conversational and requires no startup hook or saved preference.

For Windows installation checks, the source fixture copied the unmodified root catalog and build inputs from the checkout so local scratch files stayed out of the installation. The other fixture used the extracted marketplace ZIP. Each used a new profile, disabled remote discovery, registered its local directory with `codex plugin marketplace add`, ran `codex plugin add superpowers-gpt6@bettergood`, then verified `codex plugin list --marketplace bettergood`. Both reported the expected version installed and enabled. In both profiles an unauthenticated loopback capture saw only the guidance entry in the model-facing catalog.

### Observations from the extracted marketplace

| Case | Observed behavior |
| --- | --- |
| Plain | Started building the React list directly. The fixture could not reach npm, so the app's browser behavior was unverified. The activation check passed. |
| Named request | A plain-text request for Superpowers debugging loaded the debugger. The next review found the zero-value regression. After answering an unrelated question, the chat reviewed the patch again. |
| Native selection | The app-server's skill input injected the complete installed debugger. The next untagged turn loaded the review skill and identified the regression. |
| Chat | Ordinary debugging, a question and a quotation stayed off. An explicit request activated debugging. The one-task TDD exception allowed a tested fix and preserved the review handoff. Stop, ordinary diagnosis and reactivation worked in order. |
| Resume | After compaction and restart, review stayed active. After a stop and a second compaction and restart, ordinary debugging stayed off. |
| Isolation | Two distinct thread IDs shared a checkout. The second chat stayed off and the first still applied review when resumed. |
| Design | The assistant waited for approval without writing files. Approval followed by a plan-only request loaded writing-plans and produced one Markdown plan. No further approval, application edit, commit or branch change occurred. |

See the [inputs](../tests/skill-behavior/gpt63-710/chat-cases.json) and [per-turn evidence](../tests/skill-behavior/gpt63-710/evidence/installed.json). Each row records the manual assessment, changed paths and source matches. Command numbers are one-based. A compound command can print the entire installed file and then fail while reproducing a bug. The named case used wildcard paths, so the check compared the actual command output with the complete packaged text. The native selection was verified separately against the host's same-thread skill input. Reading instructions to answer a question alone did not count as activation. The temporary WSL profile was signed out after the checks.

### Repeating an installed case

Use an isolated, signed-in test profile with just the extracted plugin installed. Run the [probe](../tests/skill-behavior/gpt63-710/probe-installed.py) from the checkout root. Supply a new workspace path outside the checkout and a separate private output file for each case. The payload path points to the extracted `plugins/superpowers-gpt6` directory. Keep raw captures local.

```bash
python3 tests/skill-behavior/gpt63-710/probe-installed.py \
  --cli "$CLI" --profile "$TEST_PROFILE" --workspace "$NEW_WORKSPACE" \
  --payload "$PAYLOAD" --output "$OUTPUT" --case named
```

Repeat for `namespace`, `chat`, `resume`, `isolation`, `plain` and `design`. Inspect the observed actions and changed files on each turn before grading. The probe handles the deliberate pauses, compactions and thread switches.

## Local checks

- Both ZIPs passed all six package checks with no skips. Each plugin tree contained the 131 runtime files and its provenance record. The marketplace also contained the generated catalog. All 134 build inputs and the external checksums matched.
- The extracted helpers passed 93 native PowerShell, 20 mixed-shell, 40 Bash execution and 112 Bash workspace checks. The final rebuild changed two Markdown files and preserved all tested helper bytes. Additional SHA-256 repository tests passed for the Bash execution and mixed-shell fixtures.
- The 14 offline probe and runner tests passed on Windows and WSL2. Git Bash and WSL2 exercised the worktree fixtures, including ignored-file collisions, omitted uncommitted work, same-HEAD review and refusal to archive. Those are disposable Git and simulated host checks. One historical-plan check skipped because the old plan was absent.
- Version checks covered 12 registry entries. Hook checks passed in WSL2 (32) and Windows Git Bash (13). Pi passed 8, Hermes 28, the default OpenCode suite 5 and the brainstorm server 156. The optional live OpenCode check was outside the default suite. The Antigravity manifest passed, but its optional CLI validator was unavailable.

## Scope

The decision samples cover managed-worktree operations as proposed actions. They provide no live evidence for native archiving or deletion. Earlier [GPT-6.2 results](https://github.com/korggy/superpowers-gpt6/blob/d93979d196ef78a15d60a2afc356f4a00555cb56/docs/GPT6-VALIDATION.md) apply to a different package and client.

Local validation stops before publication. The [workspace handoff](GPT6-RELEASE.md) covers verifying the imported ref, sync result and employee visibility when a release is authorized.
