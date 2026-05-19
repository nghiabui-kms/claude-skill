# migrate-to-plugin.ps1
# Remove junction-based skill installs from ~/.claude/skills/ so they don't
# conflict with the new plugin-based install (/katalon-automation:<skill>).
#
# Safe to run multiple times. Only removes junctions/symlinks — never deletes
# real folders.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\migrate-to-plugin.ps1

$ErrorActionPreference = "Stop"

$repoRoot     = $PSScriptRoot
$skillsSource = Join-Path $repoRoot "skills"
$claudeSkills = Join-Path $env:USERPROFILE ".claude\skills"

Write-Host "Katalon Automation — migrate junction install to plugin install" -ForegroundColor Cyan
Write-Host "Source:  $skillsSource"
Write-Host "Cleanup: $claudeSkills`n"

if (-not (Test-Path $claudeSkills)) {
    Write-Host "[INFO] No ~/.claude/skills/ folder exists. Nothing to migrate." -ForegroundColor Yellow
    Write-Host "Proceed with plugin install: /plugin marketplace add <org>/claude-skill" -ForegroundColor Cyan
    exit 0
}

$removed = 0
$keptReal = 0

# Remove junctions matching skill folder names from this repo
Get-ChildItem -Path $skillsSource -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    $target = Join-Path $claudeSkills $_.Name
    if (-not (Test-Path $target)) { return }

    # Check if it's a junction (reparse point) vs a real folder
    $item = Get-Item $target -Force
    $isLink = ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq [System.IO.FileAttributes]::ReparsePoint

    if ($isLink) {
        cmd /c rmdir "$target" 2>$null
        if (-not (Test-Path $target)) {
            Write-Host "  [REMOVED]  $($_.Name)" -ForegroundColor Green
            $removed++
        } else {
            Write-Host "  [FAILED]   $($_.Name)" -ForegroundColor Red
        }
    } else {
        Write-Host "  [SKIPPED]  $($_.Name) — real folder, not a link (left untouched)" -ForegroundColor Yellow
        $keptReal++
    }
}

# Also remove _shared junction if present
$sharedTarget = Join-Path $claudeSkills "_shared"
if (Test-Path $sharedTarget) {
    $sharedItem = Get-Item $sharedTarget -Force
    $isSharedLink = ($sharedItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq [System.IO.FileAttributes]::ReparsePoint
    if ($isSharedLink) {
        cmd /c rmdir "$sharedTarget" 2>$null
        if (-not (Test-Path $sharedTarget)) {
            Write-Host "  [REMOVED]  _shared" -ForegroundColor Green
            $removed++
        }
    } else {
        Write-Host "  [SKIPPED]  _shared — real folder, not a link" -ForegroundColor Yellow
        $keptReal++
    }
}

# Check for legacy nested install at ~/.claude/skills/katalon-automation/
$legacyNested = Join-Path $claudeSkills "katalon-automation"
if (Test-Path $legacyNested) {
    Write-Host "`n[INFO] Found legacy nested folder at: $legacyNested" -ForegroundColor Yellow
    Write-Host "       This was the old (broken) install that put skills one level too deep." -ForegroundColor Yellow
    Write-Host "       If you've already migrated everything to the repo, delete it manually:" -ForegroundColor Yellow
    Write-Host "         Remove-Item `"$legacyNested`" -Recurse -Force" -ForegroundColor Gray
}

Write-Host "`n----------------------------------------" -ForegroundColor Cyan
Write-Host "Junctions removed: $removed" -ForegroundColor Green
if ($keptReal -gt 0) {
    Write-Host "Real folders skipped: $keptReal" -ForegroundColor Yellow
    Write-Host "(these were not created by install.ps1 — handle manually if needed)" -ForegroundColor Yellow
}
Write-Host "----------------------------------------`n" -ForegroundColor Cyan

Write-Host "Next steps to complete plugin migration:" -ForegroundColor Cyan
Write-Host "  1. In Claude Code:"
Write-Host "       /plugin marketplace add <your-org>/claude-skill"
Write-Host "       /plugin install katalon-automation@katalon-automation-team"
Write-Host "  2. Verify:"
Write-Host "       /plugin list"
Write-Host "  3. Try a skill:"
Write-Host "       /katalon-automation:katalon-code-review`n"
