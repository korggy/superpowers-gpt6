#requires -Version 7
param(
    [Parameter(Mandatory)][ValidateSet('control','baseline','candidate')][string]$Arm,
    [Parameter(Mandatory)][string]$CodexBinary,
    [Parameter(Mandatory)][string]$IsolatedCodexHome,
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$SourceRoot,
    [ValidateRange(1,100)][int]$Samples=5,
    [string]$PythonBinary='python'
)

$ErrorActionPreference = 'Stop'
$arguments = @(
    '-B', (Join-Path $PSScriptRoot 'decision_runner.py'),
    '--arm', $Arm.ToLowerInvariant(), '--cli', $CodexBinary,
    '--profile', $IsolatedCodexHome, '--workspace', $Workspace,
    '--output', $OutputDirectory, '--samples', $Samples
)
if ($SourceRoot) { $arguments += @('--source-root', $SourceRoot) }
& $PythonBinary @arguments
if ($LASTEXITCODE -ne 0) { throw "Decision evaluation failed for $Arm. Inspect the sample records." }
