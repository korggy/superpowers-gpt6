# BetterGood release and workspace upgrade

**Superpowers GPT-6 — BetterGood** version `7.1.0-gpt6.1` uses the existing selector `superpowers-gpt6@bettergood` and the `superpowers-gpt6:` skill namespace. Upstream Superpowers 7.1.0 supplies the release base. Individual skill names, existing `.superpowers` ledgers and the MIT attribution continue across this upgrade. Model and effort are session settings. [Upstream release](https://github.com/obra/superpowers/commit/522986dabe61efd8bee711a6ffe30df679cf6195)

## Build and inspect

From the source checkout in PowerShell 7+ with Git and Node.js, run the following commands. Pass a new directory with `-OutputDirectory` to choose another destination. Use Bash and Python 3 for the shell tests.

```powershell
$build = pwsh -NoProfile -File scripts/build-gpt6-package.ps1 | ConvertFrom-Json
$env:GPT6_TEST_MARKETPLACE = $build.marketplaceDirectory
node --test tests/package/test-gpt6-package.mjs
bash tests/codex/test-marketplace-manifest.sh
bash tests/codex/test-package-codex-plugin.sh
Get-Content -LiteralPath $build.hashes
```

| Result | Contents |
| --- | --- |
| Plugin ZIP | Installable plugin with its Codex manifest, runtime adapters, 15 workflows, Codex guidance entry, license and provenance |
| Marketplace ZIP and extracted `bettergood/` directory | Distribution catalog and the same plugin under `plugins/superpowers-gpt6/` |
| `PROVENANCE.json` inside the plugin | Source base, upstream release, previous BetterGood adaptation and SHA-256 hashes of build inputs and copied payload files |
| External `SHA256SUMS.txt` | SHA-256 of each complete ZIP |

The repository catalog at `.agents/plugins/marketplace.json` points to `./`. Its generated counterpart points to `./plugins/superpowers-gpt6`. Both refer to the same plugin name and use local sources. The workspace assigns its own plugin identifier. Codex uses native skills discovery and the manifest’s explicit empty hooks object. The shared `hooks/hooks.json` serves other hosts such as Claude Code.

The 15 existing workflows each declare `policy.allow_implicit_invocation: false`. The guidance entry `only-on-explicit-superpowers-request-in-this-chat` is the single discoverable route for direct named requests and later handoffs. Expect 16 `SKILL.md` files in each ZIP. Hosts that scan the whole skills directory may also list the guidance entry. Muse’s manifest lists the 15 workflows.

The builder copies the working files listed in the current Git revision under `skills/`, the named fork helpers and references, and the guidance entry and the required `agents/openai.yaml` for each workflow. It reads no metadata from an external checkout. Review source changes, including new files, before building. Add other intended new files explicitly to the builder. Keep the archive digests with the release handoff.

The upstream portal packager and sync scripts refuse this fork. Use the PowerShell builder for local validation. Check a fresh installation and the chat’s activation, stop and resume behavior on each target client. A successful install alone does not verify those behaviors.

## Manual BetterGood workspace upgrade

The Windows-built ZIPs target the Codex marketplace. For Unix hosts that directly execute a startup hook, install the reviewed Git revision so checkout preserves the tracked executable bits. Codex discovers skills through its manifest, and its Bash plan helpers are invoked through Bash.

1. When release is authorized, review the candidate, validation gaps and checksums. Confirm the repository URL, ref and import path configured on the **existing BetterGood marketplace**. Compare them with the intended release target.
2. Publish the reviewed revision through the approved release process. A repository-root import uses the tracked root catalog and an empty import path. A distribution import needs both the generated catalog and its adjacent `plugins/` tree at the configured path.
3. A workspace administrator opens the existing BetterGood marketplace and selects **Sync now**. Check the sync result and the version displayed for **Superpowers GPT-6 — BetterGood**. Keep existing access policies unless a policy change has been separately authorized.
4. Verify visibility and installation from an eligible employee account. Record the visible version and a successfully loaded skill on that surface. The build, source installation and workspace sync each provide different evidence. [OpenAI workspace plugin management](https://learn.chatgpt.com/docs/enterprise/plugin-management)

For a disposable CLI check, register each catalog in its own isolated profile, install `superpowers-gpt6@bettergood`, and list the marketplace. Compare the installed manifest and skill hashes with the candidate. A fresh session can then exercise the installed skill through its normal entry point. [Codex plugin structure](https://developers.openai.com/plugins/build/plugins)
