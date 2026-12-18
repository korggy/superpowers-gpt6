#requires -Version 7.0
# Native PowerShell equivalent of sdd-workspace. Usage: sdd-workspace.ps1 [-C DIR] PLAN_FILE
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

. "$PSScriptRoot/sdd-repo.ps1"
if ($args.Count -gt 0 -and $args[0] -ceq '-C') {
    Invoke-SddAtDirectory $PSCommandPath $args
}
if ($args.Count -ne 1) {
    [Console]::Error.WriteLine('usage: sdd-workspace.ps1 [-C DIR] PLAN_FILE')
    exit 2
}
$plan = [string] $args[0]
$exists = Test-Path -LiteralPath $plan -PathType Leaf
if (!$exists -and (Test-Path -LiteralPath $plan)) {
    [Console]::Error.WriteLine("no such plan file: $plan")
    exit 2
}

try {
    # Resolve-Path keeps Windows short names (MICHAE~1), while Git returns
    # long names. Rebuild existing path components from their actual names
    # so absolute and relative spellings produce the same ownership marker.
    function Normalize-ExistingPath([string] $Path) {
        if (!(Test-Path -LiteralPath $Path)) {
            # A task may have moved the plan and removed its parent directory.
            $parent = [IO.Path]::GetDirectoryName($Path)
            if (!$parent) { return $Path }
            return Join-Path (Normalize-ExistingPath $parent) ([IO.Path]::GetFileName($Path))
        }
        $item = Get-Item -LiteralPath $Path -Force
        $parent = Split-Path $item.FullName -Parent
        if (!$parent) { return $item.FullName }
        return Join-Path (Normalize-ExistingPath $parent) $item.Name
    }
    $planPath = Normalize-ExistingPath $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($plan)
    $slug = [IO.Path]::GetFileName($planPath)
    if ($slug.Length -gt 3 -and $slug.EndsWith('.md', [StringComparison]::Ordinal)) { $slug = $slug.Substring(0, $slug.Length - 3) }
    if (!$slug -or $slug -in '.', '..') { throw "cannot derive a workspace name from: $plan" }
    $root = Get-SddRepository
    $root = (Resolve-Path -LiteralPath $root).ProviderPath
    $workspaceBase = Join-Path $root '.superpowers/sdd'
    $relative = [IO.Path]::GetRelativePath($root, $planPath)
    $planId = if ($relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)") -or [IO.Path]::IsPathRooted($relative)) {
        $planPath.Replace('\', '/')
    } else { $relative.Replace('\', '/') }

    function Owns([string] $Directory) {
        $marker = Join-Path $Directory 'plan-path'
        if (![IO.File]::Exists($marker)) {
            if (!$exists -or [IO.File]::Exists($Directory)) { return $false }
            [IO.Directory]::CreateDirectory($Directory) | Out-Null
            # Publish a populated file without replacing a concurrent Bash
            # or PowerShell claim. Always check the winning marker below.
            $staged = Join-Path $Directory ".plan-path.$([guid]::NewGuid())"
            try {
                [IO.File]::WriteAllText($staged, "$planId`n", [Text.UTF8Encoding]::new($false))
                try { [IO.File]::Move($staged, $marker) }
                catch [IO.IOException] { if (![IO.File]::Exists($marker)) { throw } }
            } finally {
                if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
            }
        }
        $owner = [IO.File]::ReadAllText($marker).TrimEnd("`r", "`n")
        if ($IsWindows) {
            if ($owner -match '^/([a-zA-Z])/(.*)$') { $owner = "$($Matches[1]):/$($Matches[2])" }
            return [string]::Equals($owner, $planId, [StringComparison]::OrdinalIgnoreCase)
        }
        return $owner -ceq $planId
    }

    if ($exists) { [IO.Directory]::CreateDirectory($workspaceBase) | Out-Null }
    $ignore = Join-Path $workspaceBase '.gitignore'
    if ($exists -and ![IO.File]::Exists($ignore)) {
        $ignoreStream = $null
        try { $ignoreStream = [IO.File]::Open($ignore, 'CreateNew', 'Write', 'Read') }
        catch [IO.IOException] { if (![IO.File]::Exists($ignore)) { throw } }
        if ($null -ne $ignoreStream) {
            try {
                $rule = [Text.Encoding]::UTF8.GetBytes("*`n")
                $ignoreStream.Write($rule, 0, $rule.Length)
            } finally { $ignoreStream.Dispose() }
        }
    }
    $parentName = Split-Path (Split-Path $planPath -Parent) -Leaf
    for ($i = 0; $i -le 100; $i++) {
        $name = if ($i -eq 0) { $slug } elseif ($i -eq 1) { "$slug-$parentName" } else { "$slug-$parentName-$i" }
        $directory = Join-Path $workspaceBase $name
        if (Owns $directory) {
            Write-Output $directory
            exit 0
        }
    }
    if (!$exists) { throw "no such plan file: $plan" }
    throw "sdd-workspace: exceeded 100 workspace candidates for $slug"
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
