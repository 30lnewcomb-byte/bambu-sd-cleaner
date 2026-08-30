[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $CardRoot,
    [Parameter(Mandatory)] [object[]] $Rules
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-SafeRelativePath {
    param([Parameter(Mandatory)][string] $RelativePath)
    if ([string]::IsNullOrWhiteSpace($RelativePath)) { return $false }
    if ([System.IO.Path]::IsPathRooted($RelativePath)) { return $false }
    if ($RelativePath -match '(^|[\\/])\.\.([\\/]|$)') { return $false }
    return $true
}

if (-not (Test-Path -LiteralPath $CardRoot -PathType Container)) {
    throw "Card root does not exist: $CardRoot"
}

$rootFull = ([System.IO.Path]::GetFullPath($CardRoot)).TrimEnd('\') + '\'
$plan = [System.Collections.Generic.List[object]]::new()

foreach ($rule in $Rules) {
    $relativePath = [string]$rule.RelativePath
    if (-not (Test-SafeRelativePath $relativePath)) {
        throw "Unsafe cleanup rule path rejected: $relativePath"
    }

    $extensions = @($rule.Extensions | ForEach-Object { ([string]$_).ToLowerInvariant() })
    $directory = [System.IO.Path]::GetFullPath((Join-Path $CardRoot $relativePath))
    if (-not $directory.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Cleanup rule escaped the configured card root: $relativePath"
    }
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) { continue }

    Get-ChildItem -LiteralPath $directory -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $extensions -contains $_.Extension.ToLowerInvariant() } |
        ForEach-Object {
            $plan.Add([pscustomobject]@{
                Rule = [string]$rule.Name
                FullName = $_.FullName
                SizeBytes = [int64]$_.Length
                Extension = $_.Extension.ToLowerInvariant()
            })
        }
}

@($plan | Sort-Object FullName -Unique)
