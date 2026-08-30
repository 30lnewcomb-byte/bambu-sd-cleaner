[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:passed = 0
$script:failed = 0

function Assert-Equal {
    param(
        [Parameter(Mandatory)] $Actual,
        [Parameter(Mandatory)] $Expected,
        [Parameter(Mandatory)] [string] $Name
    )

    if ($Actual -eq $Expected) {
        $script:passed++
        Write-Host "PASS: $Name"
    }
    else {
        $script:failed++
        Write-Host "FAIL: $Name`n  Expected: $Expected`n  Actual:   $Actual"
    }
}

# These are pure safety checks for the path rules used by the cleaner.
function Test-CleanupRelativePath {
    param([string] $Path)
    return -not ([System.IO.Path]::IsPathRooted($Path) -or $Path -match '(^|[\\/])\.\.([\\/]|$)')
}

Assert-Equal (Test-CleanupRelativePath 'timelapse') $true 'simple relative cleanup path is allowed'
Assert-Equal (Test-CleanupRelativePath 'ipcam/recordings') $true 'nested relative cleanup path is allowed'
Assert-Equal (Test-CleanupRelativePath '..\outside') $false 'parent traversal is rejected'
Assert-Equal (Test-CleanupRelativePath 'folder/../../outside') $false 'nested parent traversal is rejected'
Assert-Equal (Test-CleanupRelativePath 'C:\outside') $false 'Windows absolute path is rejected'
Assert-Equal (Test-CleanupRelativePath '/outside') $false 'rooted path is rejected'

Write-Host "`nPassed: $script:passed"
Write-Host "Failed: $script:failed"

if ($script:failed -gt 0) { exit 1 }
exit 0
