[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$WhatIfOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $root 'config/user.psd1'
$identityPath = Join-Path $root 'config/card.identity.json'

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    throw 'No configuration found. Run .\setup.ps1 first.'
}
if (-not (Test-Path -LiteralPath $identityPath -PathType Leaf)) {
    throw 'No calibrated card identity found. Run .\setup.ps1 again.'
}

$config = Import-PowerShellDataFile -LiteralPath $configPath
$identity = Get-Content -LiteralPath $identityPath -Raw | ConvertFrom-Json

if ([string]::IsNullOrWhiteSpace([string]$identity.CardId)) {
    throw 'The calibrated card identity is invalid. Run .\setup.ps1 again.'
}

# Get-Volume is used because it exposes volume metadata directly; Windows PowerShell
# also updates filesystem drives when removable media is attached or removed.
$volumes = @(Get-Volume | Where-Object {
    $_.DriveLetter -and $_.DriveType -eq 'Removable'
})

$matches = @()
foreach ($volume in $volumes) {
    $rootPath = "$($volume.DriveLetter):\"
    $idPath = Join-Path $rootPath ([string]$config.CardIdFile)

    if (-not (Test-Path -LiteralPath $idPath -PathType Leaf)) {
        continue
    }

    try {
        $candidateId = (Get-Content -LiteralPath $idPath -Raw -ErrorAction Stop).Trim()
    }
    catch {
        continue
    }

    if ($candidateId -eq [string]$identity.CardId) {
        $matches += $volume
    }
}

if ($matches.Count -ne 1) {
    if ($matches.Count -eq 0) {
        Write-Host 'No configured Bambu SD card was positively identified. Nothing will be changed.'
        Write-Host 'If the card was reformatted, run .\setup.ps1 to calibrate it again.'
    }
    else {
        Write-Host 'More than one drive matched the configured identity. Nothing will be changed.'
    }
    exit 2
}

$volume = $matches[0]
$driveRoot = "$($volume.DriveLetter):\"
$targets = @()

if (-not $config.CleanupRules) {
    Write-Host 'No cleanup rules are configured. Nothing will be changed.'
    exit 0
}

foreach ($rule in @($config.CleanupRules)) {
    if ([string]::IsNullOrWhiteSpace([string]$rule.RelativePath)) {
        Write-Warning 'Ignored a cleanup rule with an empty relative path.'
        continue
    }

    # Rules must remain relative to the calibrated card root. Absolute paths,
    # drive-qualified paths, and parent traversal are rejected.
    $relativePath = [string]$rule.RelativePath
    if ([System.IO.Path]::IsPathRooted($relativePath) -or
        $relativePath -match '(^|[\\/])\.\.([\\/]|$)') {
        Write-Warning "Ignored unsafe cleanup path: $relativePath"
        continue
    }

    $directory = Join-Path $driveRoot $relativePath
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        continue
    }

    foreach ($extension in @($rule.Extensions)) {
        if ([string]::IsNullOrWhiteSpace([string]$extension)) { continue }
        $normalizedExtension = [string]$extension
        if (-not $normalizedExtension.StartsWith('.')) {
            $normalizedExtension = ".$normalizedExtension"
        }

        $targets += Get-ChildItem -LiteralPath $directory -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -ieq $normalizedExtension }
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

$logDir = Join-Path $root 'logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$logPath = Join-Path $logDir ("cleanup-{0:yyyyMMdd-HHmmss}.log" -f (Get-Date))

$deleted = 0
foreach ($file in $targets) {
    if ($PSCmdlet.ShouldProcess($file.FullName, 'Delete configured recording')) {
        Remove-Item -LiteralPath $file.FullName -Force
        Add-Content -LiteralPath $logPath -Value "DELETED`t$($file.FullName)"
        $deleted++
    }
}

Write-Host "`nCleanup complete. Deleted $deleted file(s)."
Write-Host "Audit log: $logPath"
