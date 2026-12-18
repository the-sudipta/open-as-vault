<#
.SYNOPSIS
    Adds or removes the "Open as Obsidian Vault" right-click menu entry.

.DESCRIPTION
    Dot-source this file, then call Register-ContextMenu or Unregister-ContextMenu.
    Everything is written under HKEY_CURRENT_USER, so no administrator rights
    are needed and other user accounts are not touched.
#>

$Script:MenuKeyName = 'OpenAsObsidianVault'
$Script:MenuText = 'Open as Obsidian Vault'

function Get-ContextMenuKeys {
    return @(
        "HKCU:\Software\Classes\Directory\shell\$Script:MenuKeyName",
        "HKCU:\Software\Classes\Directory\Background\shell\$Script:MenuKeyName"
    )
}

function Test-VbScriptAvailable {
    $cscript = Join-Path $env:SystemRoot 'System32\cscript.exe'
    if (-not (Test-Path -LiteralPath $cscript -PathType Leaf)) { return $false }

    $probe = Join-Path ([System.IO.Path]::GetTempPath()) ("oav-probe-{0}.vbs" -f [guid]::NewGuid())
    try {
        Set-Content -LiteralPath $probe -Value 'WScript.Quit 7' -Encoding ASCII
        & $cscript //NoLogo //B $probe | Out-Null
        return ($LASTEXITCODE -eq 7)
    }
    catch {
        return $false
    }
    finally {
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
    }
}

function Get-ContextMenuCommand {
    param([Parameter(Mandatory)][string]$InstallDir)

    if (Test-VbScriptAvailable) {
        $wscript = Join-Path $env:SystemRoot 'System32\wscript.exe'
        $launcher = Join-Path $InstallDir 'launcher.vbs'
        return ('"{0}" "{1}" "%V"' -f $wscript, $launcher)
    }

    # VBScript is switched off on this PC: call PowerShell directly.
    # A console window may flash for a moment, but everything still works.
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $script = Join-Path $InstallDir 'open-vault.ps1'
    return ('"{0}" -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "{1}" "%V"' -f $powershell, $script)
}

function Register-ContextMenu {
    param(
        [Parameter(Mandatory)][string]$InstallDir,
        [Parameter(Mandatory)][string]$IconPath
    )

    $command = Get-ContextMenuCommand -InstallDir $InstallDir
    foreach ($key in (Get-ContextMenuKeys)) {
        if (Test-Path -LiteralPath $key) {
            Remove-Item -LiteralPath $key -Recurse -Force
        }
        New-Item -Path $key -Value $Script:MenuText -Force | Out-Null
        New-ItemProperty -LiteralPath $key -Name 'Icon' -Value ('"{0}",0' -f $IconPath) -PropertyType String -Force | Out-Null
        New-Item -Path "$key\command" -Value $command -Force | Out-Null
    }
    return $command
}

function Unregister-ContextMenu {
    $removed = 0
    foreach ($key in (Get-ContextMenuKeys)) {
        if (Test-Path -LiteralPath $key) {
            Remove-Item -LiteralPath $key -Recurse -Force
            $removed++
        }
    }
    return $removed
}

function Test-ContextMenuInstalled {
    foreach ($key in (Get-ContextMenuKeys)) {
        if (-not (Test-Path -LiteralPath "$key\command")) { return $false }
    }
    return $true
}
