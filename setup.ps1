# Bambu SD Cleaner - setup
# Run from the repository root with PowerShell 7+.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$configDir = Join-Path $PSScriptRoot 'config'
$configPath = Join-Path $configDir 'user.psd1'
New-Item -ItemType Directory -Path $configDir -Force | Out-Null

Write-Host "`n🦉 Bambu SD Cleaner setup`n"
$name = Read-Host "What should the utility call you? (optional)"
if ([string]::IsNullOrWhiteSpace($name)) { $name = 'friend' }

$factoryAnswer = Read-Host "Are you using the microSD card that came with your Bambu printer? (Y/N/?)"
$factoryCard = $factoryAnswer -match '^(y|yes)$'

Write-Host "`nInsert the microSD card you want to configure, then press Enter."
Read-Host | Out-Null

$volumes = Get-Volume | Where-Object {
    $_.DriveLetter -and $_.DriveType -eq 'Removable'
}

if (-not $volumes) {
    throw 'No removable drive was detected. Insert the microSD card and run setup again.'
}

if ($volumes.Count -gt 1) {
    Write-Host "Multiple removable drives detected:"
    for ($i = 0; $i -lt $volumes.Count; $i++) {
        Write-Host "[$i] $($volumes[$i].DriveLetter):  $($volumes[$i].FileSystemLabel)"
    }
    $selection = [int](Read-Host 'Enter the number of the card to configure')
    $volume = $volumes[$selection]
} else {
    $volume = $volumes[0]
}

$driveRoot = "$($volume.DriveLetter):\"
$idFile = Join-Path $driveRoot '.bambu-sd-cleaner.id'
$cardId = [guid]::NewGuid().ToString('N')

# The identifier is deliberately harmless metadata. We do not claim that
# Bambu firmware can never see it; the project will verify behavior on hardware.
Set-Content -LiteralPath $idFile -Value $cardId -Encoding ASCII -NoNewline

$identity = [ordered]@{
    CardId = $cardId
    VolumeLabel = [string]$volume.FileSystemLabel
    FileSystem = [string]$volume.FileSystem
    DriveLetterAtCalibration = [string]$volume.DriveLetter
    FactoryCardClaimed = [bool]$factoryCard
}

$identityText = ($identity | ConvertTo-Json -Depth 3)
Set-Content -LiteralPath (Join-Path $configDir 'card.identity.json') -Value $identityText -Encoding UTF8

$config = @{
    Name = $name
    Mascot = 'SD Detective'
    SillyMode = $true
    CardIdFile = '.bambu-sd-cleaner.id'
    RequireRemovableDrive = $true
    FactoryCardClaimed = [bool]$factoryCard
    CleanupRules = @(
        @{
            Name = 'Timelapse recordings'
            RelativePath = 'timelapse'
            Extensions = @('.avi', '.mp4')
        },
        @{
            Name = 'Camera recordings'
            RelativePath = 'ipcam'
            Extensions = @('.avi', '.mp4')
        }
    )
}

$configLiteral = '@{`n' +
    "    Name = '$($config.Name.Replace("'", "''"))'`n" +
    "    Mascot = '$($config.Mascot)'`n" +
    "    SillyMode = `$true`n" +
    "    CardIdFile = '$($config.CardIdFile)'`n" +
    "    RequireRemovableDrive = `$true`n" +
    "    FactoryCardClaimed = `$($config.FactoryCardClaimed.ToString().ToLower())`n" +
    "    CleanupRules = @(`n" +
    "        @{ Name = 'Timelapse recordings'; RelativePath = 'timelapse'; Extensions = @('.avi', '.mp4') },`n" +
    "        @{ Name = 'Camera recordings'; RelativePath = 'ipcam'; Extensions = @('.avi', '.mp4') }`n" +
    "    )`n" +
    "}`n"

Set-Content -LiteralPath $configPath -Value $configLiteral -Encoding UTF8

Write-Host "`n🦉 Calibration complete!"
Write-Host "Configured card: $driveRoot"
Write-Host "Factory card: $factoryCard"
Write-Host "The factory-card setting is informational; reformatted or user-purchased cards are supported."
Write-Host "`nRun .\src\Invoke-BambuSdCleaner.ps1 -WhatIf to preview cleanup.`n"
