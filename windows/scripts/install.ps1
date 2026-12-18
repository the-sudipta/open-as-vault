#Requires -Version 5.1
<#
.SYNOPSIS
    Installs "Open as Obsidian Vault" in the Windows right-click menu.

.DESCRIPTION
    1. Finds Obsidian.exe (or asks you to pick it).
    2. Copies the small helper scripts to %LOCALAPPDATA%\OpenAsVault.
    3. Adds the menu entry for the current user (no admin rights needed).

.PARAMETER ObsidianPath
    Use this Obsidian.exe instead of searching for it.

.PARAMETER Quiet
    Never show a dialog or wait for input (for automation and CI).
#>
[CmdletBinding()]
param(
    [string]$ObsidianPath,
    [switch]$Quiet
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'console-ui.ps1')
. (Join-Path $PSScriptRoot 'find-obsidian.ps1')
. (Join-Path $PSScriptRoot 'context-menu.ps1')

$Script:InstallDir = Join-Path $env:LOCALAPPDATA 'OpenAsVault'
$Script:RuntimeFiles = @('open-vault.ps1', 'find-obsidian.ps1', 'launcher.vbs')

function Request-ObsidianPath {
    if ($Quiet) { return $null }

    Write-Note 'Obsidian.exe was not found automatically. Please select it.'
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object -TypeName System.Windows.Forms.OpenFileDialog
        $dialog.Title = 'Select Obsidian.exe'
        $dialog.Filter = 'Obsidian (Obsidian.exe)|Obsidian*.exe|Programs (*.exe)|*.exe'
        $dialog.CheckFileExists = $true
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            return $dialog.FileName
        }
        return $null
    }
    catch {
        $typed = Read-Host '   Paste the full path to Obsidian.exe'
        return $typed.Trim().Trim('"')
    }
}

function Resolve-ObsidianPath {
    if ($ObsidianPath) {
        if (-not (Test-ObsidianExe -Candidate $ObsidianPath)) {
            throw "This is not a valid Obsidian.exe path: $ObsidianPath"
        }
        return [System.IO.Path]::GetFullPath($ObsidianPath.Trim('"'))
    }

    $found = Find-ObsidianExe
    if ($found) { return $found }

    $picked = Request-ObsidianPath
    if ($picked -and (Test-ObsidianExe -Candidate $picked)) {
        return [System.IO.Path]::GetFullPath($picked)
    }
    throw ('Obsidian.exe could not be found. Install Obsidian from https://obsidian.md, ' +
        'open it once, then run this installer again.')
}

function Install-RuntimeFiles {
    param([Parameter(Mandatory)][string]$ExePath)

    if (-not (Test-Path -LiteralPath $Script:InstallDir)) {
        New-Item -ItemType Directory -Path $Script:InstallDir -Force | Out-Null
    }
    foreach ($name in $Script:RuntimeFiles) {
        $target = Join-Path $Script:InstallDir $name
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $target -Force
        # Files from a downloaded zip carry a "came from the internet" mark.
        # Removing it stops Windows from asking every time the menu is used.
        Unblock-File -LiteralPath $target -ErrorAction SilentlyContinue
    }

    $settings = [ordered]@{ obsidianPath = $ExePath; installedAt = (Get-Date).ToString('o') }
    $utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText((Join-Path $Script:InstallDir 'settings.json'),
        ($settings | ConvertTo-Json), $utf8NoBom)
}

function Write-HowToUse {
    Write-Host ''
    Write-Host '   All done! How to use it:' -ForegroundColor Green
    Write-Host '     1. Right-click any folder (or the empty space inside one).'
    Write-Host '     2. Choose "Open as Obsidian Vault".'
    Write-Host ''
    Write-Note 'Windows 11: the entry is under "Show more options" (or press Shift + F10).'
    Write-Note 'To remove it later, double-click Uninstall.bat.'
}

function Invoke-Install {
    Write-Banner -Subtitle 'Installer'

    if ($env:OS -ne 'Windows_NT') { throw 'This installer is for Windows only.' }

    Write-Step 'Looking for Obsidian...'
    $exe = Resolve-ObsidianPath
    Write-Done "Found Obsidian: $exe"

    Write-Step 'Copying helper files...'
    Install-RuntimeFiles -ExePath $exe
    Write-Done "Helper files are in $Script:InstallDir"

    Write-Step 'Adding the right-click menu entry...'
    [void](Register-ContextMenu -InstallDir $Script:InstallDir -IconPath $exe)
    if (-not (Test-ContextMenuInstalled)) { throw 'The menu entry could not be written to the registry.' }
    Write-Done '"Open as Obsidian Vault" is now in your right-click menu.'

    Write-HowToUse
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        Invoke-Install
        exit 0
    }
    catch {
        Write-Failure $_.Exception.Message
        exit 1
    }
}
