<#
.SYNOPSIS
    Renumber "Step N:" labels in iPipeline/Groovy test scripts.

.DESCRIPTION
    Rules:
      - Top-level `"Step N:"` labels are renumbered sequentially: 1, 2, 3, ...
      - `"Step N:"` labels nested inside an `if (true) { ... }` block are
        renumbered as `"Step N.M:"` where N is the most recent top-level step
        number and M increments from 1 inside the block.
      - Brace tracking determines nesting. Other block types (e.g.
        `with { ... }`) do NOT trigger sub-numbering — only `if (true) { ... }`.

.PARAMETER Path
    Path to the script file to renumber. Required.

.PARAMETER DryRun
    Print the result to stdout without writing.

.PARAMETER Output
    Write to this path instead of overwriting the input.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File renumber_steps.ps1 -Path test.groovy
    powershell -ExecutionPolicy Bypass -File renumber_steps.ps1 -Path test.groovy -DryRun
    powershell -ExecutionPolicy Bypass -File renumber_steps.ps1 -Path test.groovy -Output fixed.groovy
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,

    [switch]$DryRun,

    [string]$Output
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Write-Error "File not found: $Path"
    exit 1
}

# Resolve to absolute path so .NET file APIs use the right working directory.
$absPath = (Resolve-Path -LiteralPath $Path).Path

# Read the file (BOM-aware UTF8 decode).
$text = [System.IO.File]::ReadAllText($absPath, [System.Text.UTF8Encoding]::new($false))

# Preserve original line endings.
$useCRLF = $text -match "`r`n"
$lines = $text -split "`r?`n"

$stepRe   = [regex]'"Step\s+\d+(?:\.\d+)?\s*:'
$ifTrueRe = [regex]'\bif\s*\(\s*true\s*\)\s*\{'

$mainCounter      = 0
$subCounter       = 0
$braceDepth       = 0
$ifTrueEntryDepth = $null   # $null means not inside an if(true) block
$topChanges       = 0
$subChanges       = 0

$out = New-Object System.Collections.Generic.List[string]

foreach ($line in $lines) {
    $startsIfTrue = $ifTrueRe.IsMatch($line)

    if ($stepRe.IsMatch($line)) {
        if ($null -ne $ifTrueEntryDepth) {
            $subCounter++
            $newNum = "$mainCounter.$subCounter"
            $subChanges++
        } else {
            $mainCounter++
            $subCounter = 0
            $newNum = "$mainCounter"
            $topChanges++
        }
        $line = $stepRe.Replace($line, '"Step ' + $newNum + ':', 1)
    }

    $out.Add($line)

    $opens  = ([regex]::Matches($line, '\{')).Count
    $closes = ([regex]::Matches($line, '\}')).Count

    if ($startsIfTrue -and $null -eq $ifTrueEntryDepth) {
        # Entry depth is the brace depth BEFORE this line's braces are counted.
        $ifTrueEntryDepth = $braceDepth
    }

    $braceDepth += $opens - $closes

    if ($null -ne $ifTrueEntryDepth -and $braceDepth -le $ifTrueEntryDepth) {
        $ifTrueEntryDepth = $null
    }
}

$sep = if ($useCRLF) { "`r`n" } else { "`n" }
$newText = ($out -join $sep)

if ($DryRun) {
    Write-Output $newText
    exit 0
}

# Resolve output path (may not exist yet, so build manually).
if ($Output) {
    if ([System.IO.Path]::IsPathRooted($Output)) {
        $dst = $Output
    } else {
        $dst = Join-Path -Path (Get-Location).Path -ChildPath $Output
    }
} else {
    $dst = $absPath
}

# Write as UTF-8 without BOM (standard for Groovy source files).
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($dst, $newText, $enc)

Write-Output "Renumbered $topChanges top-level step(s) and $subChanges sub-step(s). Wrote: $dst"