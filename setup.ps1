# Bambu SD Cleaner - setup wizard
# PowerShell 7+ recommended.

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$configDir = Join-Path $PSScriptRoot 'config'
$configPath = Join-Path $configDir 'user.psd1'
$identityPath = Join-Path $configDir 'card.identity.json'
New-Item -ItemType Directory -Path $configDir -Force | Out-Null

function Read-Choice {
    param(
        [Parameter(Mandatory)] [string]$Prompt,
        [Parameter(Mandatory)] [string[]]$Allowed
    )

    do {
        $value = (Read-Host $Prompt).Trim().ToLowerInvariant()
    } while ($value -notin $Allowed)

    return $value
}

Write-Host "`n=== Bambu SD Cleaner setup ===`n"
$name = (Read-Host 'What should the utility call you? (optional)').Trim()
if ([string]::IsNullOrWhiteSpace($name)) { $name = 'friend' }

Write-Host "`nWhich kind of card are you configuring?"
Write-Host '[Y] Factory Bambu card'
Write-Host '[N] Purchased/other card'
Write-Host '[U] Unsure'
$cardType = Read-Choice 'Choose Y, N, or U' @('y','yes','n','no','u','unknown')
$factoryCard = $cardType -in @('y','yes')
$cardTypeName = if ($factoryCard) { 'factory' } elseif ($cardType -in @('n','no')) { 'purchased-or-other' } else { 'unknown' }

Write-Host "`nInsert the microSD card you want to configure, then press Enter."
Read-Host | Out-Null

$volumes = @(Get-Volume | Where-Object {
    $_.DriveLetter -and $_.DriveType -eq 'Removable'
})

if ($volumes.Count -eq 0) {
    throw 'No removable drive was detected. Insert the microSD card and run setup again.'
}

if ($volumes.Count -eq 1) {
    $volume = $volumes[0]
} else {
    Write-Host "`nMultiple removable drives were detected:"
    for ($i = 0; $i -lt $volumes.Count; $i++) {
        $label = if ([string]::IsNullOrWhiteSpace([string]$volumes[$i].FileSystemLabel)) { '(no label)' } else { $volumes[$i].FileSystemLabel }
        Write-Host "[$i] $($volumes[$i].DriveLetter):  $label  $($volumes[$i].FileSystem)"
    }

    do {
        $rawSelection = Read-Host 'Enter the number of the intended card'
        $validSelection = [int]::TryParse($rawSelection, [ref]$selection) -and
            $selection -ge 0 -and $selection -lt $volumes.Count
    } while (-not $validSelection)

    $volume = $volumes[$selection]
}

$driveRoot = "$($volume.DriveLetter):\"
$label = if ([string]::IsNullOrWhiteSpace([string]$volume.FileSystemLabel)) { '(no label)' } else { [string]$volume.FileSystemLabel }

Write-Host "`nSelected card: $driveRoot"
Write-Host "Label: $label"
Write-Host "Filesystem: $($volume.FileSystem)"
Write-Host "Card type: $cardTypeName"

$confirm = Read-Choice 'Calibrate this card? (Y/N)' @('y','yes','n','no')
if ($confirm -in @('n','no')) {
    Write-Host 'Calibration cancelled. Nothing was written to the card.'
    exit 0
}

# The identifier is intentionally harmless metadata. Hidden/system attributes are
# requested when supported, but the project does NOT claim that printer firmware
# can never observe this file. Hardware testing is required before making that claim.
$idFileName = '.bambu-sd-cleaner.id'
$idFile = Join-Path $driveRoot $idFileName
$cardId = [guid]::NewGuid().ToString('N')
Set-Content -LiteralPath $idFile -Value $cardId -Encoding ASCII -NoNewline
try {
    $item = Get-Item -LiteralPath $idFile -Force
    $item.Attributes = $item.Attributes -bor [System.IO.FileAttributes]::Hidden -bor [System.IO.FileAttributes]::System
} catch {
    Write-Warning 'The identifier was created, but Windows could not apply hidden/system attributes. The identifier remains harmless metadata.'
}

# Verify the identifier immediately before declaring calibration successful.
$writtenId = (Get-Content -LiteralPath $idFile -Raw).Trim()
if ($writtenId -ne $cardId) {
    throw 'Calibration verification failed. The card identity was not read back correctly.'
}

$identity = [ordered]@{
    CardId = $cardId
    VolumeLabel = [string]$volume.FileSystemLabel
    FileSystem = [string]$volume.FileSystem
    DriveLetterAtCalibration = [string]$volume.DriveLetter
    FactoryCardClaimed = [bool]$factoryCard
    CardType = $cardTypeName
    IdentifierFile = $idFileName
    CalibratedUtc = [DateTime]::UtcNow.ToString('o')
}

$identity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $identityPath -Encoding UTF8

$configLiteral = @"
@{
    Name = '$($name.Replace("'", "''"))'
    Mascot = 'SD Detective'
    SillyMode = `$true
    CardIdFile = '$idFileName'
    RequireRemovableDrive = `$true
    FactoryCardClaimed = `$($factoryCard.ToString().ToLowerInvariant())
    CleanupRules = @(
        @{ Name = 'Timelapse recordings'; RelativePath = 'timelapse'; Extensions = @('.avi', '.mp4') },
        @{ Name = 'Camera recordings'; RelativePath = 'ipcam'; Extensions = @('.avi', '.mp4') }
    )
}
"@
Set-Content -LiteralPath $configPath -Value $configLiteral -Encoding UTF8

Write-Host "`nCalibration complete. No cleanup was performed."
Write-Host "Factory-card contents are informational only; a reformatted or purchased card is valid."
Write-Host "Next: run .\src\Invoke-BambuSdCleaner.ps1 -WhatIf to preview the configured cleanup.`n"
