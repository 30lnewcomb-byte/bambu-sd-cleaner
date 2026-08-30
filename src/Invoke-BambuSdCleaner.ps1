[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$WhatIfOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $root 'config/user.psd1'
$identityPath = Join-Path $root 'config/card.identity.json'

if (-not (Test-Path -LiteralPath $configPath)) {
    throw 'No configuration found. Run .\setup.ps1 first.'
}
if (-not (Test-Path -LiteralPath $identityPath)) {
    throw 'No calibrated card identity found. Run .\setup.ps1 again.'
}

$config = Import-PowerShellDataFile -LiteralPath $configPath
$identity = Get-Content -LiteralPath $identityPath -Raw | ConvertFrom-Json

$volumes = Get-Volume | Where-Object {
    $_.DriveLetter -and $_.DriveType -eq 'Removable'
}

$matches = @()
foreach ($volume in $volumes) {
    $rootPath = "$($volume.DriveLetter):\"
    $idPath = Join-Path $rootPath $config.CardIdFile
    if (Test-Path -LiteralPath $idPath) {
        $candidateId = (Get-Content -LiteralPath $idPath -Raw).Trim()
        if ($candidateId -eq $identity.CardId) {
            $matches += $volume
        }
    }
}

if ($matches.Count -ne 1) {
    if ($matches.Count -eq 0) {
        Write-Host "No configured Bambu SD card was positively identified. Nothing will be changed."
        Write-Host "If the card was reformatted, run .\setup.ps1 to calibrate it again."
    } else {
        Write-Host "More than one drive matched the configured identity. Nothing will be changed."
    }
    exit 2
}

$volume = $matches[0]
$driveRoot = "$($volume.DriveLetter):\"
$targets = @()

foreach ($rule in $config.CleanupRules) {
    $directory = Join-Path $driveRoot $rule.RelativePath
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        continue
    }

    foreach ($extension in $rule.Extensions) {
        $targets += Get-ChildItem -LiteralPath $directory -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -ieq $extension }
    }
}

$targets = @($targets | Sort-Object FullName -Unique)
$totalBytes = ($targets | Measure-Object -Property Length -Sum).Sum
if ($null -eq $totalBytes) { $totalBytes = 0 }

Write-Host "`n🦉 $($config.Name), I found $($targets.Count) configured recording file(s)."
Write-Host "Card: $driveRoot"
Write-Host "Potential space to reclaim: $([math]::Round($totalBytes / 1MB, 2)) MB"

if ($targets.Count -eq 0) {
    Write-Host 'Nothing to clean. The storage gremlin is currently unemployed.'
    exit 0
}

if ($WhatIfOnly) {
    Write-Host "`nDRY RUN — no files will be deleted."
    $targets | Select-Object FullName, Length | Format-Table -AutoSize
    exit 0
}

$answer = Read-Host "`nShould I clean these configured recordings? (Y/N)"
if ($answer -notmatch '^(y|yes)$') {
    Write-Host 'Cleanup cancelled. Nothing was deleted.'
    exit 0
}

$deleted = 0
foreach ($file in $targets) {
    if ($PSCmdlet.ShouldProcess($file.FullName, 'Delete configured recording')) {
        Remove-Item -LiteralPath $file.FullName -Force
        $deleted++
    }
}

Write-Host "`nCleanup complete. Deleted $deleted file(s)."
