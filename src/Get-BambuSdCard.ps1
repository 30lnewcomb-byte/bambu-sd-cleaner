[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-ConfiguredBambuSdCard {
    param(
        [Parameter(Mandatory)] [string] $CardIdFile,
        [Parameter(Mandatory)] [string] $ExpectedCardId
    )

    $matches = @()

    foreach ($volume in (Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Removable' })) {
        $root = "$($volume.DriveLetter):\"
        $idPath = Join-Path $root $CardIdFile

        if (-not (Test-Path -LiteralPath $idPath -PathType Leaf)) { continue }

        try {
            $candidate = (Get-Content -LiteralPath $idPath -Raw -ErrorAction Stop).Trim()
        }
        catch {
            continue
        }

        if ($candidate -eq $ExpectedCardId) {
            $matches += $volume
        }
    }

    if ($matches.Count -eq 1) {
        return $matches[0]
    }

    if ($matches.Count -eq 0) {
        throw 'The configured SD card was not positively identified.'
    }

    throw 'More than one removable drive matched the configured SD card identity.'
}

Export-ModuleMember -Function Get-ConfiguredBambuSdCard
