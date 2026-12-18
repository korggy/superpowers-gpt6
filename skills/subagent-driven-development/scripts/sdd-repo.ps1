#requires -Version 7.0
# Dot-sourced by the native plan helpers. Git selects the caller's worktree.
function Get-SddRepository([switch] $WithCommit) {
    $result = @(& git rev-parse --show-toplevel 2>&1)
    if ($LASTEXITCODE -eq 0) {
        $root = [string] $result[0]
        if (!$WithCommit) { return $root }
        $result = @(& git -C $root rev-parse --verify 'HEAD^{commit}' 2>&1)
        if ($LASTEXITCODE -eq 0) { return $root }
    }
    throw "Run the SDD helper from the Git working tree you're executing in (current directory: $PWD). For operations requiring HEAD, make a first commit. Git said: $($result[0])"
}

# Apply a leading -C once and restore the caller's PowerShell session location.
function Invoke-SddAtDirectory([string] $File, [object[]] $Arguments) {
    $directory = [string] $Arguments[1]
    if (!$directory -or !(Test-Path -LiteralPath $directory -PathType Container)) {
        [Console]::Error.WriteLine("bad -C directory: $directory")
        exit 2
    }
    $remaining = @($Arguments | Select-Object -Skip 2)
    if ($remaining.Count -gt 0 -and $remaining[0] -ceq '-C') {
        [Console]::Error.WriteLine('expected plan file after -C DIR')
        exit 2
    }
    Push-Location -LiteralPath $directory
    try {
        & $File @remaining
        $code = $LASTEXITCODE
    } finally { Pop-Location }
    exit $code
}

# Publish a complete LF, UTF-8 document in a single move on the target volume.
function Write-SddDocument([string] $Path, [string[]] $Lines) {
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $parent = [IO.Path]::GetDirectoryName($target)
    if (![IO.Directory]::Exists($parent)) { throw "output directory does not exist: $parent" }
    if ([IO.Directory]::Exists($target)) { throw "output path is a directory: $Path" }
    if ([IO.File]::Exists($target) -and
        ([IO.File]::GetAttributes($target) -band [IO.FileAttributes]::ReparsePoint)) {
        throw "output path is a symlink: $Path"
    }
    $staged = Join-Path $parent ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($staged, ($Lines -join "`n") + "`n", [Text.UTF8Encoding]::new($false))
        [IO.File]::Move($staged, $target, $true)
    } finally {
        if ([IO.File]::Exists($staged)) { [IO.File]::Delete($staged) }
    }
}
