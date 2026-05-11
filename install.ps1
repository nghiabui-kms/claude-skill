# install.ps1
# Install team Claude skills by creating directory junctions in ~/.claude/skills/
# pointing to skill folders in this repo. No admin required.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#
# To uninstall:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall

[CmdletBinding()]
param(
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"

# --- Paths ---
$repoRoot     = $PSScriptRoot
$skillsSource = Join-Path $repoRoot "skills"
$sharedSource = Join-Path $repoRoot "_shared"
$claudeSkills = Join-Path $env:USERPROFILE ".claude\skills"

# --- Pre-checks ---
if (-not (Test-Path $skillsSource)) {
    Write-Host "[ERROR] Skills folder not found: $skillsSource" -ForegroundColor Red
    Write-Host "Run this script from the repo root." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $claudeSkills)) {
    New-Item -ItemType Directory -Path $claudeSkills -Force | Out-Null
    Write-Host "[INFO] Created $claudeSkills" -ForegroundColor Yellow
}

# --- Helper: remove existing junction/folder ---
function Remove-ExistingLink {
    param([string]$Path)
    if (Test-Path $Path) {
        # Use rmdir which works for both folders and junctions
        cmd /c rmdir "$Path" 2>$null
        if (Test-Path $Path) {
            # If still exists, it's a regular folder - skip with warning
            Write-Host "  [WARN] $(Split-Path $Path -Leaf) is a real folder, not a link. Skipped." -ForegroundColor Yellow
            return $false
        }
    }
    return $true
}

# --- Uninstall mode ---
if ($Uninstall) {
    Write-Host "Uninstalling skills from: $claudeSkills`n" -ForegroundColor Cyan
    $count = 0

    Get-ChildItem -Path $skillsSource -Directory | ForEach-Object {
        $target = Join-Path $claudeSkills $_.Name
        if (Test-Path $target) {
            if (Remove-ExistingLink -Path $target) {
                Write-Host "  [REMOVED] $($_.Name)" -ForegroundColor Green
                $count++
            }
        }
    }

    $sharedTarget = Join-Path $claudeSkills "_shared"
    if (Test-Path $sharedTarget) {
        if (Remove-ExistingLink -Path $sharedTarget) {
            Write-Host "  [REMOVED] _shared" -ForegroundColor Green
            $count++
        }
    }

    Write-Host "`nUninstalled $count link(s)." -ForegroundColor Cyan
    Write-Host "Restart Claude Code to take effect." -ForegroundColor Cyan
    exit 0
}

# --- Install mode ---
Write-Host "Installing skills..." -ForegroundColor Cyan
Write-Host "  Source: $skillsSource"
Write-Host "  Target: $claudeSkills`n"

$installed = 0
$skipped   = 0

# Link each skill folder that contains a SKILL.md
Get-ChildItem -Path $skillsSource -Directory | ForEach-Object {
    $skillName   = $_.Name
    $skillMd     = Join-Path $_.FullName "SKILL.md"
    $linkTarget  = Join-Path $claudeSkills $skillName

    if (-not (Test-Path $skillMd)) {
        Write-Host "  [SKIP] $skillName (no SKILL.md)" -ForegroundColor DarkYellow
        $skipped++
        return
    }

    if (-not (Remove-ExistingLink -Path $linkTarget)) {
        $skipped++
        return
    }

    cmd /c mklink /J "$linkTarget" "$($_.FullName)" | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  [OK]   $skillName" -ForegroundColor Green
        $installed++
    } else {
        Write-Host "  [FAIL] $skillName" -ForegroundColor Red
        $skipped++
    }
}

# Link _shared if it exists (used by some skills)
if (Test-Path $sharedSource) {
    $sharedTarget = Join-Path $claudeSkills "_shared"
    if (Remove-ExistingLink -Path $sharedTarget) {
        cmd /c mklink /J "$sharedTarget" "$sharedSource" | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "  [OK]   _shared" -ForegroundColor Green
            $installed++
        }
    }
}

# --- Summary ---
Write-Host "`n----------------------------------------" -ForegroundColor Cyan
Write-Host "Installed: $installed" -ForegroundColor Green
if ($skipped -gt 0) {
    Write-Host "Skipped:   $skipped" -ForegroundColor Yellow
}
Write-Host "----------------------------------------`n" -ForegroundColor Cyan

Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Restart Claude Code:  exit -> claude"
Write-Host "  2. Verify:               type 'What skills are available?'"
Write-Host "  3. Test:                 /<skill-name>`n"