#requires -Version 7.0
# Prepend the plan header and extract one task, matching the Bash helper.
# Usage: task-brief.ps1 [-C DIR] PLAN_FILE TASK_NUMBER [OUTFILE]
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/sdd-repo.ps1"
if ($args.Count -gt 0 -and $args[0] -ceq '-C') {
    Invoke-SddAtDirectory $PSCommandPath $args
}
if ($args.Count -lt 2 -or $args.Count -gt 3) {
    [Console]::Error.WriteLine('usage: task-brief.ps1 [-C DIR] PLAN_FILE TASK_NUMBER [OUTFILE]')
    exit 2
}
$plan = [string] $args[0]
$number = [string] $args[1]
if ($number -cnotmatch '\A[A-Za-z0-9]+(?:\.[A-Za-z0-9]+)*\z' -or $number -notmatch '[0-9]') {
    [Console]::Error.WriteLine("invalid task ID: $number")
    exit 2
}
try {
    $null = Get-SddRepository
    if (!(Test-Path -LiteralPath $plan -PathType Leaf)) {
        $directory = & "$PSScriptRoot/sdd-workspace.ps1" $plan
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        $cached = Join-Path $directory "task-$number-brief.md"
        # File.Exists alone accepts the wrong task ID casing on Windows.
        if ($cached -cnotin [IO.Directory]::GetFiles($directory, "task-$number-brief.md") -or
            [IO.FileInfo]::new($cached).Length -eq 0) { throw "no such plan file: $plan" }
        [Console]::Error.WriteLine("task-brief: warning: $plan not found; serving cached brief")
        $lines = [IO.File]::ReadAllLines($cached)
        $outFile = $cached
        if ($args.Count -eq 3) {
            $outFile = [string] $args[2]
            if ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($outFile) -cne $cached) {
                Write-SddDocument $outFile $lines
            }
        }
        Write-Output "wrote ${outFile}: $($lines.Count) lines"
        exit 0
    }
    $preamble = [Collections.Generic.List[string]]::new()
    $inPhase = $inQuote = $false
    $footer = -1
    $lines = [Collections.Generic.List[string]]::new()
    $shapedHeadings = [Collections.Generic.List[string]]::new()
    $spellings = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
    $heading = '^(#+)[ \t]+Task[ \t]+([A-Za-z0-9]+(?:\.[A-Za-z0-9]+)*)'
    $fence = ''
    $inTask = $false
    $found = 0
    $tasks = 0
    $lineNumber = 0
    foreach ($line in [IO.File]::ReadAllLines((Resolve-Path -LiteralPath $plan).ProviderPath)) {
        $lineNumber++
        if ($fence) {
            if ($line -match ('^ {0,3}' + [regex]::Escape($fence) + '{' + $fenceLength + ',}[ \t]*$')) {
                $fence = ''
            } elseif ($line -cmatch '^#+[ \t]+Task[ \t]') {
                $hiddenHeading = $true
            }
        } elseif ($line -match '^ {0,3}(`{3,}|~{3,})(.*)$' -and
                  !($Matches[1][0] -eq '`' -and $Matches[2].Contains('`'))) {
            $fence = [string] $Matches[1][0]
            $fenceLength = $Matches[1].Length
            $fenceLine = $lineNumber
            $hiddenHeading = $false
        } elseif ($line -cmatch $heading) {
            $depth = $Matches[1].Length
            $id = $Matches[2]
            if ($id -match '[0-9]') {
                if ($spellings.ContainsKey($id) -and $spellings[$id] -cne $id) {
                    [Console]::Error.WriteLine("task IDs $($spellings[$id]) and $id differ only by case in $plan")
                    exit 3
                }
                $spellings[$id] = $id
                $tasks++
                # A subsequent task, including a child, makes any provisional
                # footer part of the task body again.
                $footer = -1
                $child = $inTask -and $depth -gt $level -and $id.StartsWith($number, [StringComparison]::Ordinal) -and
                    $id.Substring($number.Length) -cmatch '^[A-Za-z.]'
                if (!$child) {
                    $inTask = $id -ceq $number
                    $level = $depth
                    if ($inTask) { $found++ }
                }
            }
        } elseif ($shapedHeadings.Count -lt 5 -and $line -match '^#+[ \t]+[^ \t]+[ \t]+[A-Za-z0-9.]*[0-9]') {
            $shapedHeadings.Add($line)
        }
        if (!$tasks) {
            if (!$fence -and $line -cmatch '^#+[ \t]+(Chunk|Phase|Wave|Stage|Part|Milestone|Batch|Group)([ \t]+[0-9A-Za-z]+|[ \t]*[:—–-])') {
                $inPhase = $true
            }
            if ($inPhase) { continue }
            if (!$fence -and $line -cmatch '^>[ \t]*\*\*For agentic workers:\*\*') { $inQuote = $true }
            if ($inQuote) {
                if (!$fence -and $line.StartsWith('>')) { continue }
                $inQuote = $false
                if ($line -match '^[ \t]*$' -and (!$preamble.Count -or $preamble[-1] -match '^[ \t]*$')) { continue }
            }
            if ($preamble.Count -or $line -notmatch '^[ \t]*$') { $preamble.Add($line) }
        } elseif ($inTask) {
            if (!$fence -and $footer -lt 0 -and $lines.Count -and
                $line -cmatch '^(#+)[ \t]+[^ \t]' -and $Matches[1].Length -le $level) {
                $footer = $lines.Count
            }
            $lines.Add($line)
        }
    }
    if ($found -gt 1) {
        [Console]::Error.WriteLine("task $number is ambiguous in $plan (duplicate task headings)")
        exit 3
    }
    if ($fence) {
        $where = "the code fence opened at line $fenceLine of $plan never closes"
        if ($hiddenHeading -and ($inTask -or !$found)) {
            [Console]::Error.WriteLine("task-brief: $where and hides a Task heading. Close the fence and rerun.")
            if ($inTask) { exit 4 }
        } elseif ($inTask -and $footer -lt 0) {
            [Console]::Error.WriteLine("task-brief: warning: $where. It hides no Task heading, so this brief is complete.")
        }
    }
    if (!$found) {
        if (!$tasks -and $shapedHeadings.Count -and !($fence -and $hiddenHeading)) {
            [Console]::Error.WriteLine('Task headings must use the English word "Task". Headings shaped like tasks:')
            foreach ($item in $shapedHeadings) { [Console]::Error.WriteLine("  $item") }
        }
        [Console]::Error.WriteLine("task $number not found in $plan (no heading matching 'Task $number')")
        exit 3
    }
    if ($footer -ge 0) {
        [Console]::Error.WriteLine("task-brief: Task $number ends before the plan-level heading '$($lines[$footer])'. The remaining plan text is in no brief.")
        $lines.RemoveRange($footer, $lines.Count - $footer)
    }
    while ($preamble.Count -and $preamble[-1] -match '^(---)?[ \t]*$') {
        $preamble.RemoveAt($preamble.Count - 1)
    }
    if ($preamble.Count) {
        $lines = @(
            '> **From the plan header.** Its Global Constraints bind this task. The'
            '> rest is context for the whole plan, not work for this task: your'
            "> requirements are the Task $number section after the line of dashes."
            ''
        ) + $preamble.ToArray() + @('', '---', '') + $lines.ToArray()
    }
    # Validate before creating the workspace or touching an explicit output.
    if ($args.Count -eq 3) { $outFile = [string] $args[2] }
    else {
        $directory = & "$PSScriptRoot/sdd-workspace.ps1" $plan
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        $outFile = Join-Path $directory "task-$number-brief.md"
    }
    Write-SddDocument $outFile $lines
    Write-Output "wrote ${outFile}: $($lines.Count) lines"
    exit 0
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
