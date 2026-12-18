#requires -Version 7.0
# Run with: pwsh -NoProfile -File tests/powershell/test-plan-helpers.ps1
# No Pester or Bash dependency. Fixtures live in a disposable Git repository.
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$ep = Join-Path $repoRoot 'skills/executing-plans/scripts'
$sdd = Join-Path $repoRoot 'skills/subagent-driven-development/scripts'
$pwsh = (Get-Command pwsh -CommandType Application | Select-Object -First 1).Source
$git = (Get-Command git -CommandType Application | Select-Object -First 1).Source
$script:failures = 0
$script:checks = 0

function Check([bool] $Condition, [string] $Name) {
    $script:checks++
    if ($Condition) { Write-Output "  [PASS] $Name" }
    else { Write-Output "  [FAIL] $Name"; $script:failures++ }
}

function Run([string] $File, [string[]] $Arguments = @(), [string] $Directory = $script:fixture) {
    $start = [Diagnostics.ProcessStartInfo]::new($pwsh)
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.WorkingDirectory = $Directory
    # Prove the PowerShell route works without Bash or Unix utilities on PATH.
    $start.Environment['PATH'] = "$(Split-Path $pwsh)$([IO.Path]::PathSeparator)$(Split-Path $git)"
    foreach ($value in @('-NoProfile', '-File', $File) + $Arguments) {
        $start.ArgumentList.Add($value)
    }
    $process = [Diagnostics.Process]::Start($start)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        return @{ Code = $process.ExitCode; Out = $stdout.GetAwaiter().GetResult(); Err = $stderr.GetAwaiter().GetResult() }
    } finally { $process.Dispose() }
}

function WriteText([string] $Path, [string] $Value) {
    [IO.File]::WriteAllText($Path, $Value, [Text.UTF8Encoding]::new($false))
}

foreach ($file in @("$ep/task-start.ps1", "$ep/task-done.ps1", "$sdd/sdd-workspace.ps1", "$sdd/task-brief.ps1", "$sdd/review-package.ps1")) {
    Check (Test-Path -LiteralPath $file -PathType Leaf) "native helper exists: $(Split-Path $file -Leaf)"
}
if ($script:failures) { exit 1 }

$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$testRoot = Join-Path $tempBase "superpowers-plan-helpers-$([guid]::NewGuid())"
$script:fixture = Join-Path $testRoot 'repo with spaces'
New-Item -ItemType Directory -Path $script:fixture -Force | Out-Null
$originalLocation = Get-Location
try {
    Set-Location -LiteralPath $script:fixture
    & $git init -q -b main .
    if ($LASTEXITCODE) { throw 'git init failed' }
    & $git config --local core.autocrlf false
    $fixtureAlias = $script:fixture
    $script:fixture = (Resolve-Path -LiteralPath (& $git rev-parse --show-toplevel)).ProviderPath
    Set-Location -LiteralPath $script:fixture
    $plan = 'plan with spaces.md'
    WriteText (Join-Path $script:fixture $plan) @'
# Plan

> **For agentic workers:** Controller only.
> Controller continuation.

## Global Constraints

Global constraint applies to every task.

---

## Phase 1: Intro
Phase introduction only.

## Task 1: First task

Keep this complete task text.
```markdown
## Task 2: This is a fenced example, not a boundary
```
Include the text after the fence.

   ~~~~markdown
## Task 2: This tilde fence is also an example
   ~~~
## Task 10: A shorter fence does not close it
   ~~~~
Keep the text after the tilde fence.

````markdown
## Task 2: This longer fence is an example
```
## Task 10: The short backtick fence is still inside
````
Keep the text after the longer fence.

## Task 2: Second task

Do not include this in Task 1.

## Task 3: Argument fidelity

Verify literal command arguments.

## Task 10: Tenth task

Do not confuse task prefixes.

## Execution handoff
After all tasks.
'@
    & $git add -- $plan
    & $git -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -qm fixture
    if ($LASTEXITCODE) { throw 'fixture commit failed' }
    $base = (& $git rev-parse HEAD).Trim()

    $result = Run "$ep/task-start.ps1" @($plan)
    Check ($result.Code -eq 2) 'task-start requires a task number'
    $result = Run "$ep/task-start.ps1" @('missing.md', '1')
    Check ($result.Code -eq 2 -and $result.Err -match 'no such plan') 'missing plan errors before creating artifacts'
    $result = Run "$ep/task-start.ps1" @($plan, '../outside')
    Check ($result.Code -eq 2) 'task number cannot escape the workspace'

    $result = Run "$ep/task-start.ps1" @($plan, '1')
    $workspace = [IO.Path]::GetFullPath((Join-Path $script:fixture '.superpowers/sdd/plan with spaces'))
    $brief = Join-Path $workspace 'task-1-brief.md'
    Check ($result.Code -eq 0 -and $result.Out.Contains("brief: $brief") -and $result.Out.Contains("base: $base")) 'task-start handles spaced paths and reports HEAD'
    if ($result.Code -ne 0 -or !$result.Out.Contains("brief: $brief")) { Write-Output "    expected brief: $brief; actual: $($result.Out) $($result.Err)" }
    $briefText = Get-Content -LiteralPath $brief -Raw
    Check ($briefText.Contains('fenced example') -and $briefText.Contains('after the fence') -and !$briefText.Contains('Second task') -and !$briefText.Contains('Tenth task')) 'task extraction respects fences and exact task boundaries'
    Check ($briefText.Contains('after the tilde fence') -and $briefText.Contains('after the longer fence')) 'tilde, indented, and longer fences do not introduce false task boundaries'
    Check ($briefText.Contains('From the plan header') -and $briefText.Contains('Global constraint') -and
        !$briefText.Contains('Controller') -and !$briefText.Contains('Phase') -and !$briefText.Contains("`r")) 'brief carries LF plan context without controller or phase instructions'
    $result = Run "$sdd/task-brief.ps1" @($plan, '10')
    $lastText = [IO.File]::ReadAllText((Join-Path $workspace 'task-10-brief.md'))
    Check ($result.Code -eq 0 -and $lastText.Contains('Tenth task') -and !$lastText.Contains('After all tasks') -and
        $result.Err.Contains('Execution handoff')) 'last task stops at a plan-level footer and identifies it'
    $result = Run "$sdd/task-brief.ps1" @($plan, '99')
    Check ($result.Code -eq 3 -and $result.Err -match 'not found') 'missing task returns exit 3'
    Check (!(Test-Path -LiteralPath (Join-Path $workspace 'task-99-brief.md'))) 'missing task does not create an empty brief'
    $sentinel = Join-Path $testRoot 'must preserve.md'
    WriteText $sentinel 'preserve this file'
    $result = Run "$sdd/task-brief.ps1" @($plan, '99', $sentinel)
    Check ($result.Code -eq 3 -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') 'missing task cannot truncate an explicit output file'
    $explicitBrief = Join-Path $testRoot 'explicit brief.md'
    $result = Run "$sdd/task-brief.ps1" @($plan, '2', $explicitBrief)
    Check ($result.Code -eq 0 -and (Get-Content -LiteralPath $explicitBrief -Raw).Contains('Second task')) 'task-brief honors an explicit output path'
    $outDirectory = Join-Path $testRoot 'invalid output'
    [IO.Directory]::CreateDirectory($outDirectory) | Out-Null
    $result = Run "$sdd/task-brief.ps1" @($plan, '2', $outDirectory)
    Check ($result.Code -eq 2 -and ![IO.Directory]::GetFileSystemEntries($outDirectory).Length) 'a directory output leaves no staged files behind'
    $result = Run "$sdd/sdd-workspace.ps1" @((Join-Path $fixtureAlias $plan))
    Check ($result.Code -eq 0 -and $result.Out.Trim() -eq $workspace) 'absolute and relative plan spellings reuse the same workspace'
    if ($result.Out.Trim() -ne $workspace) { Write-Output "    expected workspace: $workspace; actual: $($result.Out) $($result.Err)" }
    Check ((Get-Content -LiteralPath (Join-Path $workspace 'plan-path') -Raw).Trim() -eq $plan) 'workspace marker uses the repository-relative plan path'
    Check ((@(& $git status --porcelain) -join "`n") -notmatch '\.superpowers') 'workspace artifacts are self-ignoring'

    $otherPlanDir = Join-Path $script:fixture 'other'
    New-Item -ItemType Directory -Path $otherPlanDir | Out-Null
    Copy-Item -LiteralPath $plan -Destination (Join-Path $otherPlanDir $plan)
    $result = Run "$sdd/sdd-workspace.ps1" @("other/$plan")
    Check ($result.Code -eq 0 -and $result.Out.Trim() -eq "$workspace-other") 'same-basename plans receive distinct workspaces'
    $ignorePath = Join-Path $script:fixture '.superpowers/sdd/.gitignore'
    WriteText $ignorePath "*`n!*/progress.md`n"
    $result = Run "$sdd/sdd-workspace.ps1" @($plan)
    Check ((Get-Content -LiteralPath $ignorePath -Raw) -eq "*`n!*/progress.md`n") 'existing workspace ignore rules are preserved'

    $oldLog = Join-Path $testRoot 'old verification.log'
    WriteText $oldLog "checks passed at $base`n"
    WriteText (Join-Path $script:fixture 'work.txt') "new work`n"
    & $git add -- work.txt
    & $git -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -qm work -m "Review this full commit body"
    if ($LASTEXITCODE) { throw 'fixture task commit failed' }
    $head = (& $git rev-parse HEAD).Trim()
    $testCommand = Join-Path $testRoot 'test command.ps1'
    WriteText $testCommand @'
[Console]::Out.WriteLine('first output')
1..8 | ForEach-Object { [Console]::Out.WriteLine("output $_") }
[Console]::Error.WriteLine('captured stderr')
[Console]::Out.WriteLine('PASS')
exit 0
'@
    $result = Run "$ep/task-done.ps1" @($plan, '1', $base, '--', $pwsh, '-NoProfile', '-File', $testCommand)
    $ledger = Join-Path $workspace 'progress.md'
    $log = Join-Path $workspace 'task-1-tests.log'
    $ledgerText = Get-Content -LiteralPath $ledger -Raw
    $logText = Get-Content -LiteralPath $log -Raw
    Check ($result.Code -eq 0 -and $ledgerText.Contains("Task 1: complete (commits $($base.Substring(0,7))..$($head.Substring(0,7))")) 'passing native command appends the task and commit range'
    Check ($logText.Contains('first output') -and $logText.Contains('captured stderr') -and $logText.Contains('PASS')) 'full stdout and stderr are captured'
    Check ($result.Out.Contains('PASS') -and !$result.Out.Contains('first output')) 'task-done prints only the log tail plus ledger result'

    WriteText $testCommand "[Console]::Error.WriteLine('FAILED'); exit 17`n"
    $result = Run "$ep/task-done.ps1" @($plan, '2', $base, '--', $pwsh, '-NoProfile', '-File', $testCommand)
    Check ($result.Code -eq 17 -and $result.Err -match 'NOT recorded') 'failed test exit status is propagated'
    Check ((Get-Content -LiteralPath $ledger -Raw) -eq $ledgerText) 'failed test leaves the completion ledger unchanged'
    Check ((Get-Content -LiteralPath (Join-Path $workspace 'task-2-tests.log') -Raw).Contains('FAILED')) 'failure output is retained'

    WriteText $testCommand 'exit 0'
    $result = Run "$ep/task-done.ps1" @($plan, '2', $base, '--', $testCommand)
    Check ($result.Code -eq 0 -and (Get-Content -LiteralPath $ledger -Raw).Contains('→ exit 0 (no output), log: task-2-tests.log')) 'PowerShell script command and silent success are supported'

    $marker = Join-Path $testRoot 'must-not-run.txt'
    WriteText $testCommand "[IO.File]::WriteAllText('$($marker.Replace("'", "''"))', 'ran')"
    $result = Run "$ep/task-done.ps1" @($plan, '2', 'not-a-revision', '--', $pwsh, '-NoProfile', '-File', $testCommand)
    Check ($result.Code -eq 2 -and !(Test-Path -LiteralPath $marker)) 'invalid BASE prevents test execution'
    $result = Run "$ep/task-done.ps1" @('missing.md', '2', $base, '--', $pwsh, '-NoProfile', '-File', $testCommand)
    Check ($result.Code -eq 2 -and !(Test-Path -LiteralPath $marker)) 'invalid plan prevents test execution'
    $result = Run "$ep/task-done.ps1" @($plan, '99', $base, '--', $testCommand)
    Check ($result.Code -eq 3 -and !(Test-Path -LiteralPath $marker)) 'nonexistent task prevents command side effects'
    if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker }
    $result = Run "$ep/task-done.ps1" @($plan, '../escape', $base, '--', $testCommand)
    Check ($result.Code -eq 2 -and !(Test-Path -LiteralPath $marker)) 'invalid task ID prevents command side effects'
    $result = Run "$ep/task-done.ps1" @($plan, '2', '--help', '--', $testCommand)
    Check ($result.Code -eq 2 -and !(Test-Path -LiteralPath $marker)) 'option-like BASE cannot become a Git option or run the command'
    $blob = (& $git rev-parse 'HEAD:work.txt').Trim()
    $result = Run "$ep/task-done.ps1" @($plan, '2', $blob, '--', $testCommand)
    Check ($result.Code -eq 2 -and !(Test-Path -LiteralPath $marker)) 'non-commit BASE prevents command side effects'
    $result = Run "$ep/task-done.ps1" @($plan, '2', $base, '--', 'superpowers-command-does-not-exist')
    Check ($result.Code -eq 127) 'missing test executable reports exit 127'

    WriteText $testCommand '[Console]::Out.WriteLine((ConvertTo-Json -InputObject @($args) -Compress))'
    $literalArguments = @('with spaces', '', 'say "hello"', "single'quote", '; echo injected', 'a&b|c', '$(touch should-not-exist)', '`literal', '--flag', 'trailing\', "line one`nline two", 'naïve')
    $result = Run "$ep/task-done.ps1" (@($plan, '3', $base, '--', $pwsh, '-NoProfile', '-File', $testCommand) + $literalArguments)
    $received = @(Get-Content -LiteralPath (Join-Path $workspace 'task-3-tests.log') -Raw | ConvertFrom-Json)
    Check ($result.Code -eq 0 -and (ConvertTo-Json -InputObject $received -Compress) -eq (ConvertTo-Json -InputObject $literalArguments -Compress)) 'native argv preserves empty strings, spaces, quotes, metacharacters, and boundaries'
    if ((ConvertTo-Json -InputObject $received -Compress) -ne (ConvertTo-Json -InputObject $literalArguments -Compress)) {
        Write-Output "    expected: $(ConvertTo-Json -InputObject $literalArguments -Compress)"
        Write-Output "    received: $(ConvertTo-Json -InputObject $received -Compress)"
    }
    Check (!(Test-Path -LiteralPath 'should-not-exist')) 'test arguments are never evaluated as shell expressions'
    $result = Run "$ep/task-done.ps1" (@($plan, '3', $base, '--', $testCommand) + $literalArguments)
    $received = @(Get-Content -LiteralPath (Join-Path $workspace 'task-3-tests.log') -Raw | ConvertFrom-Json)
    Check ($result.Code -eq 0 -and (ConvertTo-Json -InputObject $received -Compress) -eq (ConvertTo-Json -InputObject $literalArguments -Compress)) 'direct .ps1 invocation preserves literal argv too'
    Check (![IO.File]::ReadAllText($ledger).Contains("line one`nline two")) 'newlines in arguments cannot split the ledger record'

    $batch = Join-Path $testRoot 'unsupported.cmd'
    WriteText $batch '@echo should not execute'
    $result = Run "$ep/task-done.ps1" @($plan, '3', $base, '--', $batch)
    Check ($result.Code -eq 126) 'Windows batch wrappers are rejected without shell evaluation'

    $evidence = Join-Path $testRoot 'existing verification.log'
    WriteText $evidence "existing targeted checks: PASS`n"
    $result = Run "$ep/task-done.ps1" @($plan, '10', $base, '--evidence', $evidence, $head, '0', 'earlier targeted checks')
    Check ($result.Code -eq 0 -and [IO.File]::ReadAllText($ledger).Contains('Task 10: complete') -and [IO.File]::ReadAllText($ledger).Contains('→ exit 0 — existing targeted checks: PASS (log: task-10-tests.log)')) 'applicable recorded evidence closes a task without a dummy test command'
    $ledgerBefore = [IO.File]::ReadAllText($ledger)
    $result = Run "$ep/task-done.ps1" @($plan, '10', $base, '--evidence', $evidence, $base, '0', 'stale checks')
    Check ($result.Code -eq 3 -and [IO.File]::ReadAllText($ledger) -eq $ledgerBefore) 'recorded evidence for a different HEAD cannot mark completion'
    $result = Run "$ep/task-done.ps1" @($plan, '10', $base, '--evidence', $evidence, $head, '19', 'failing checks')
    Check ($result.Code -eq 19 -and [IO.File]::ReadAllText($ledger) -eq $ledgerBefore) 'recorded failure preserves its exit status and cannot mark completion'

    foreach ($invalid in @(
        @('missing.log', $head, '0', 'missing log'),
        @($evidence, 'bad-head', '0', 'invalid commit'),
        @($evidence, $head, '256', 'invalid status'),
        @($evidence, $head, '0', '   ')
    )) {
        $result = Run "$ep/task-done.ps1" (@($plan, '10', $base, '--evidence') + $invalid)
        Check ($result.Code -eq 2 -and [IO.File]::ReadAllText($ledger) -eq $ledgerBefore) "invalid evidence cannot complete task ($invalid)"
    }

    # The branch and HEAD now point past the commit covered by oldLog.
    $taskLog = Join-Path $workspace 'task-10-tests.log'
    foreach ($unpinned in 'HEAD', 'main', $head.Substring(0, 12)) {
        $result = Run "$ep/task-done.ps1" @($plan, '10', $base, '--evidence', $oldLog, $unpinned, '0', 'old checks')
        Check ($result.Code -eq 2 -and [IO.File]::ReadAllText($ledger) -ceq $ledgerBefore -and
            [IO.File]::ReadAllText($taskLog) -ceq [IO.File]::ReadAllText($evidence)) "unpinned evidence ($unpinned) preserves the task log and ledger"
    }

    $result = Run "$sdd/review-package.ps1" @($plan, $base, $head)
    $package = (Get-ChildItem -LiteralPath $workspace -Filter 'review-*.diff').FullName
    $packageText = Get-Content -LiteralPath $package -Raw
    Check ($result.Code -eq 0 -and $packageText.Contains('## Commits') -and $packageText.Contains('## Files changed') -and $packageText.Contains('+new work') -and $packageText.Contains('Review this full commit body') -and !$packageText.Contains("`r")) 'review package contains commits, stat, and full task diff'
    $explicitPackage = Join-Path $testRoot 'explicit package.diff'
    $result = Run "$sdd/review-package.ps1" @($plan, $base, $head, $explicitPackage)
    Check ($result.Code -eq 0 -and (Test-Path -LiteralPath $explicitPackage)) 'review package honors an explicit output path'
    $result = Run "$sdd/review-package.ps1" @($plan, 'bad-base', $head)
    Check ($result.Code -eq 2) 'review package rejects invalid BASE'
    $result = Run "$sdd/review-package.ps1" @($plan, $base, 'bad-head')
    Check ($result.Code -eq 2) 'review package rejects invalid HEAD'
    $result = Run "$sdd/review-package.ps1" @($plan, $head, $head)
    Check ($result.Code -eq 3 -and $result.Err -match 'empty commit range') 'review package rejects empty commit ranges'
    $result = Run "$sdd/review-package.ps1" @($plan, $head, $base)
    Check ($result.Code -eq 3 -and $result.Err -match 'not a descendant') 'review package rejects a range not rooted at BASE'
    $result = Run "$sdd/review-package.ps1" @($plan, '--help', $head, $sentinel)
    Check ($result.Code -eq 2 -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') 'invalid review revision preserves existing output'

    $mixed = Join-Path $script:fixture 'mixed IDs.md'
    WriteText $mixed @'
## Task 6: Parent
BODY-6
### Task 6b: Child
BODY-6b
## Task 2.1: Sibling
BODY-2.1
### Task A1: New section at deeper level
BODY-A1
'@
    foreach ($case in @(
        @{ Id = '6'; Bodies = 'BODY-6,BODY-6b' },
        @{ Id = '6b'; Bodies = 'BODY-6b' },
        @{ Id = '2.1'; Bodies = 'BODY-2.1' },
        @{ Id = 'A1'; Bodies = 'BODY-A1' }
    )) {
        $result = Run "$ep/task-start.ps1" @($mixed, $case.Id)
        $mixedBrief = Join-Path $script:fixture ".superpowers/sdd/mixed IDs/task-$($case.Id)-brief.md"
        $bodies = (Get-Content -LiteralPath $mixedBrief | Where-Object { $_ -like 'BODY-*' }) -join ','
        Check ($result.Code -eq 0 -and $bodies -ceq $case.Bodies) "task-start extracts exactly the nested section for $($case.Id)"
        $result = Run "$ep/task-done.ps1" @($mixed, $case.Id, $base, '--evidence', $evidence, $head, '0', 'mixed task ID')
        Check ($result.Code -eq 0 -and $result.Out.Contains("Task $($case.Id): complete")) "task-done records whole ID $($case.Id)"
    }
    $caseDir = Join-Path $script:fixture '.superpowers/sdd/mixed IDs'
    $caseFiles = @('task-A1-brief.md', 'task-A1-tests.log', 'progress.md') | ForEach-Object { Join-Path $caseDir $_ }
    $caseBefore = (Get-FileHash -LiteralPath $caseFiles).Hash -join ','
    [IO.File]::AppendAllText($mixed, "`n## Task a1: Different task`n")
    $result = Run "$ep/task-done.ps1" @($mixed, 'a1', $base, '--evidence', $evidence, $head, '0', 'wrong task')
    Check ($result.Code -eq 3 -and $result.Err -match 'differ only by case' -and
        ((Get-FileHash -LiteralPath $caseFiles).Hash -join ',') -eq $caseBefore) 'case-only task IDs cannot replace the previous brief, evidence or ledger'

    $fenced = Join-Path $testRoot 'unclosed.md'
    WriteText $fenced "## Task 6b: Active`n   ~~~~text`n## Task A1: Hidden`n"
    $result = Run "$sdd/task-brief.ps1" @($fenced, '6b', $sentinel)
    Check ($result.Code -eq 4 -and $result.Err -match 'line 2.*never closes' -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') 'unclosed fence hiding a boundary preserves the existing brief'
    WriteText $fenced "## Task 6b: Active`n   ~~~~text`nexample`n"
    $result = Run "$sdd/task-brief.ps1" @($fenced, '6b', $explicitBrief)
    Check ($result.Code -eq 0 -and $result.Err -match 'warning' -and [IO.File]::ReadAllText($explicitBrief).Contains('example')) 'unclosed trailing fence with no hidden heading warns and emits the brief'
    WriteText $fenced "## Tarea 6b: Uno`n"
    $result = Run "$sdd/task-brief.ps1" @($fenced, '6b', $sentinel)
    Check ($result.Code -eq 3 -and $result.Err.Contains('English word "Task"') -and $result.Err.Contains('## Tarea 6b')) 'translated heading diagnostic includes an example from the plan'

    $archive = Join-Path $script:fixture 'old folder'
    [IO.Directory]::CreateDirectory($archive) | Out-Null
    $archivedPlan = Join-Path $archive 'moved.md'
    WriteText $archivedPlan "## Task A1: Previous plan`nCached instructions`n## Task 6: Uncached`n"
    $result = Run "$ep/task-start.ps1" @($archivedPlan, 'A1')
    $owned = Join-Path $script:fixture '.superpowers/sdd/moved'
    Check ($result.Code -eq 0 -and $result.Out.Contains($owned)) 'task-start caches the original brief before a move'
    Move-Item -LiteralPath $archive -Destination (Join-Path $script:fixture 'new folder')
    $result = Run "$sdd/sdd-workspace.ps1" @('new folder/moved.md')
    Check ($result.Code -eq 0 -and $result.Out.Trim() -eq "$owned-new folder") 'new plan location cannot steal the original ledger'
    $result = Run "$sdd/task-brief.ps1" @('old folder/sub/../moved.md', 'A1', $explicitBrief)
    Check ($result.Code -eq 0 -and $result.Err.Contains('serving cached brief') -and
        [IO.File]::ReadAllText($explicitBrief).Contains('Cached instructions')) 'cached brief survives removal of its parent directory'
    foreach ($id in '6', 'a1') {
        $result = Run "$sdd/task-brief.ps1" @($archivedPlan, $id, $sentinel)
        Check ($result.Code -eq 2 -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') "deleted plan rejects an uncached or case-mismatched ID $id"
    }
    $result = Run "$ep/task-done.ps1" @($archivedPlan, 'A1', $base, '--evidence', $evidence, $head, '0', 'cached task')
    Check ($result.Code -eq 0 -and [IO.File]::Exists((Join-Path $owned 'progress.md'))) 'previously cached task can complete at the original location'
    $result = Run "$sdd/review-package.ps1" @($archivedPlan, $base, $head, $explicitPackage)
    Check ($result.Code -eq 0) 'review can use a moved plan at its previously claimed location'
    $result = Run "$sdd/review-package.ps1" @('missing.md', $head, $head, $sentinel)
    Check ($result.Code -eq 2 -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') 'unclaimed plan fails before range checks even with an explicit output'

    $slug = '.gitignore.md'
    WriteText (Join-Path $script:fixture $slug) "## Task 1`n"
    $result = Run "$sdd/sdd-workspace.ps1" @($slug)
    Check ($result.Code -eq 0 -and $result.Out.Trim().EndsWith('.gitignore-repo with spaces') -and
        [IO.File]::ReadAllText($ignorePath) -eq "*`n!*/progress.md`n") 'a plan named .gitignore.md preserves existing rules and uses the next candidate'
    $cap = Join-Path $script:fixture '.superpowers/sdd/cap'
    WriteText (Join-Path $script:fixture 'cap.md') "## Task 1`n"
    foreach ($i in 0..100) {
        $candidate = if ($i -eq 0) { $cap } elseif ($i -eq 1) { "$cap-repo with spaces" } else { "$cap-repo with spaces-$i" }
        [IO.Directory]::CreateDirectory($candidate) | Out-Null
        WriteText (Join-Path $candidate 'plan-path') "other-$i/cap.md`n"
    }
    $result = Run "$sdd/sdd-workspace.ps1" @('cap.md')
    Check ($result.Code -eq 2 -and ![IO.Directory]::Exists("$cap-repo with spaces-101")) 'workspace collision search stops at 100'

    $unborn = Join-Path $testRoot 'unborn'
    & $git init -q $unborn
    if ($LASTEXITCODE) { throw 'unborn fixture init failed' }
    foreach ($spec in @(
        @{ File = "$sdd/sdd-workspace.ps1"; Rest = @($mixed) },
        @{ File = "$sdd/task-brief.ps1"; Rest = @($mixed, 'A1', $explicitBrief) },
        @{ File = "$sdd/review-package.ps1"; Rest = @($mixed, $base, $head) }
    )) {
        $result = Run $spec.File (@('-C', "$testRoot/missing directory") + $spec.Rest)
        Check ($result.Code -eq 2 -and $result.Err -match 'bad -C directory') "invalid -C fails for $(Split-Path $spec.File -Leaf)"
        $result = Run $spec.File (@('-C', $testRoot) + $spec.Rest)
        Check ($result.Code -eq 2 -and $result.Err -match 'working tree') "outside-repository call fails for $(Split-Path $spec.File -Leaf)"
    }
    foreach ($spec in @(
        @{ File = "$ep/task-start.ps1"; Rest = @($mixed, '6b') },
        @{ File = "$ep/task-done.ps1"; Rest = @($mixed, '6b', $base, '--', $testCommand) },
        @{ File = "$sdd/review-package.ps1"; Rest = @($mixed, $base, $head) }
    )) {
        $result = Run $spec.File $spec.Rest $unborn
        Check ($result.Code -eq 2 -and $result.Err -match 'first commit') "unborn HEAD fails for $(Split-Path $spec.File -Leaf)"
    }

    $duplicatePlan = Join-Path $testRoot 'duplicate plan.md'
    WriteText $duplicatePlan "## Task 1: One`nfirst`n## Task 1: Again`nsecond`n"
    $result = Run "$sdd/task-brief.ps1" @($duplicatePlan, '1', $sentinel)
    Check ($result.Code -eq 3 -and [IO.File]::ReadAllText($sentinel) -eq 'preserve this file') 'ambiguous duplicate tasks preserve existing output'

    # A changed file can share the previous commit. Use the direct PowerShell
    # invocation from the reference to check the uncommitted bytes themselves.
    WriteText (Join-Path $script:fixture 'work.txt') 'updated working copy'
    WriteText $testCommand 'if ((Get-Content -LiteralPath work.txt -Raw) -cne "updated working copy") { exit 1 }; "verified working copy"'
    $direct = & "$ep/task-done.ps1" $plan '2' $head '--' $testCommand
    Check ($LASTEXITCODE -eq 0 -and $direct -contains 'verified working copy' -and
        [IO.File]::ReadAllText($ledger).Contains("$($head.Substring(0,7))..$($head.Substring(0,7))")) 'direct PowerShell call verifies changed inputs even when HEAD equals BASE'

    $ledgerBefore = [IO.File]::ReadAllText($ledger)
    WriteText $testCommand @'
& git -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit --allow-empty -qm 'HEAD changed during verification'
exit $LASTEXITCODE
'@
    $result = Run "$ep/task-done.ps1" @($plan, '1', $base, '--', $testCommand)
    Check ($result.Code -eq 3 -and [IO.File]::ReadAllText($ledger) -eq $ledgerBefore) 'a HEAD change during verification cannot record completion'
} finally {
    Set-Location -LiteralPath $originalLocation.Path
    $resolvedTestRoot = [IO.Path]::GetFullPath($testRoot)
    if ([IO.Path]::GetDirectoryName($resolvedTestRoot).TrimEnd('\', '/') -eq $tempBase.TrimEnd('\', '/') -and
        (Split-Path $resolvedTestRoot -Leaf) -match '^superpowers-plan-helpers-[0-9a-f-]+$') {
        Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
    } else { throw "Refusing fixture cleanup outside the temporary test directory: $resolvedTestRoot" }
}
Write-Output "Checks: $script:checks; failures: $script:failures"
if ($script:failures) { exit 1 }
