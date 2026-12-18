#Requires -Version 5.1
<#
.SYNOPSIS
    Removes "Open as Obsidian Vault" from the Windows right-click menu.

.DESCRIPTION
    Removes the menu entry and the helper files in %LOCALAPPDATA%\OpenAsVault.
    Your vaults, your notes and Obsidian's own settings are never touched.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'console-ui.ps1')
. (Join-Path $PSScriptRoot 'context-menu.ps1')

$Script:InstallDir = Join-Path $env:LOCALAPPDATA 'OpenAsVault'

function Invoke-Uninstall {
    Write-Banner -Subtitle 'Uninstaller'

    if ($env:OS -ne 'Windows_NT') { throw 'This uninstaller is for Windows only.' }

    Write-Step 'Removing the right-click menu entry...'
    $removed = Unregister-ContextMenu
    if ($removed -gt 0) { Write-Done 'Menu entry removed.' }
    else { Write-Note 'The menu entry was not installed.' }

    Write-Step 'Removing helper files...'
    if (Test-Path -LiteralPath $Script:InstallDir) {
        Remove-Item -LiteralPath $Script:InstallDir -Recurse -Force
        Write-Done "Deleted $Script:InstallDir"
    }
    else {
        Write-Note 'No helper files were found.'
    }

    Write-Host ''
    Write-Host '   Open as Vault has been removed. Your vaults and notes are untouched.' -ForegroundColor Green
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        Invoke-Uninstall
        exit 0
    }
    catch {
        Write-Failure $_.Exception.Message
        exit 1
    }
}
