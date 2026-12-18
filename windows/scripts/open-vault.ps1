#Requires -Version 5.1
<#
.SYNOPSIS
    Opens a folder as an Obsidian vault.

.DESCRIPTION
    Called by the "Open as Obsidian Vault" right-click menu entry.

    Known vault:  Obsidian opens it straight away.
    New folder:   the folder is added to Obsidian's vault list (obsidian.json),
                  then Obsidian opens it. If Obsidian is running, it is restarted
                  first, because Obsidian only reads its vault list at start-up.

.PARAMETER Path
    The folder to open.

.PARAMETER Quiet
    Show no dialogs and answer every question with "yes" (tests and automation).
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path,

    [switch]$Quiet
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$Script:AppTitle = 'Open as Vault'
$Script:IsWindowsOS = ($env:OS -eq 'Windows_NT')
$Script:StopTimeoutSeconds = 20

. (Join-Path $PSScriptRoot 'find-obsidian.ps1')

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

function Get-ObsidianConfigFile {
    return Join-Path (Join-Path $env:APPDATA 'obsidian') 'obsidian.json'
}

function Get-SettingsFile {
    return Join-Path $PSScriptRoot 'settings.json'
}

function Get-LogFile {
    return Join-Path $PSScriptRoot 'open-as-vault.log'
}

function ConvertTo-VaultPath {
    param([Parameter(Mandatory)][string]$RawPath)

    # Explorer can hand over "D:\" as  D:"  so stray quotes are removed first.
    $clean = $RawPath.Trim().Trim('"').Trim()
    if (-not $clean) { throw 'No folder was given.' }

    $full = [System.IO.Path]::GetFullPath($clean)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full.Length -gt $root.Length) {
        $full = $full.TrimEnd([char[]]@('\', '/'))
    }
    return $full
}

function Test-DriveRoot {
    param([Parameter(Mandatory)][string]$VaultPath)
    return ([System.IO.Path]::GetPathRoot($VaultPath) -eq $VaultPath)
}

function Test-SamePath {
    param([string]$First, [string]$Second)

    if (-not $First -or -not $Second) { return $false }
    $a = $First.TrimEnd([char[]]@('\', '/'))
    $b = $Second.TrimEnd([char[]]@('\', '/'))
    if ($Script:IsWindowsOS) {
        return [string]::Equals($a, $b, [System.StringComparison]::OrdinalIgnoreCase)
    }
    return [string]::Equals($a, $b, [System.StringComparison]::Ordinal)
}

# ---------------------------------------------------------------------------
# Obsidian vault list (obsidian.json)
# ---------------------------------------------------------------------------

function Read-ObsidianConfig {
    param([Parameter(Mandatory)][string]$ConfigFile)

    $config = $null
    if (Test-Path -LiteralPath $ConfigFile -PathType Leaf) {
        $raw = [System.IO.File]::ReadAllText($ConfigFile, [System.Text.Encoding]::UTF8)
        if (-not [string]::IsNullOrWhiteSpace($raw)) {
            $config = $raw | ConvertFrom-Json
        }
    }
    if ($null -eq $config) {
        $config = New-Object -TypeName PSObject
    }
    if (-not $config.PSObject.Properties['vaults'] -or $null -eq $config.vaults) {
        $config | Add-Member -NotePropertyName 'vaults' -NotePropertyValue (New-Object -TypeName PSObject) -Force
    }
    return $config
}

function Get-VaultEntries {
    param([Parameter(Mandatory)]$Config)
    return @($Config.vaults.PSObject.Properties)
}

function Find-VaultId {
    param(
        [Parameter(Mandatory)]$Config,
        [Parameter(Mandatory)][string]$VaultPath
    )

    foreach ($entry in (Get-VaultEntries -Config $Config)) {
        $value = $entry.Value
        if ($null -ne $value -and $value.PSObject.Properties['path']) {
            if (Test-SamePath -First ([string]$value.path) -Second $VaultPath) {
                return $entry.Name
            }
        }
    }
    return $null
}

function Get-OpenVaultIds {
    param([Parameter(Mandatory)]$Config)

    $ids = @()
    foreach ($entry in (Get-VaultEntries -Config $Config)) {
        $value = $entry.Value
        if ($null -ne $value -and $value.PSObject.Properties['open'] -and $value.open -eq $true) {
            $ids += $entry.Name
        }
    }
    return $ids
}

function New-VaultId {
    param([Parameter(Mandatory)]$Config)

    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        do {
            $bytes = New-Object -TypeName byte[] -ArgumentList 8
            $rng.GetBytes($bytes)
            $id = -join ($bytes | ForEach-Object { $_.ToString('x2') })
        } while ($Config.vaults.PSObject.Properties[$id])
    }
    finally {
        $rng.Dispose()
    }
    return $id
}

function Get-UnixTimeMs {
    $epoch = New-Object -TypeName DateTime -ArgumentList 1970, 1, 1, 0, 0, 0, ([DateTimeKind]::Utc)
    return [long][Math]::Floor(([DateTime]::UtcNow - $epoch).TotalMilliseconds)
}

function Add-Vault {
    param(
        [Parameter(Mandatory)]$Config,
        [Parameter(Mandatory)][string]$VaultPath
    )

    $id = New-VaultId -Config $Config
    $entry = New-Object -TypeName PSObject
    $entry | Add-Member -NotePropertyName 'path' -NotePropertyValue $VaultPath
    $entry | Add-Member -NotePropertyName 'ts' -NotePropertyValue (Get-UnixTimeMs)
    $Config.vaults | Add-Member -NotePropertyName $id -NotePropertyValue $entry
    return $id
}

function Set-VaultsOpen {
    param(
        [Parameter(Mandatory)]$Config,
        [string[]]$Ids
    )

    foreach ($id in @($Ids)) {
        if (-not $id) { continue }
        $prop = $Config.vaults.PSObject.Properties[$id]
        if ($prop -and $null -ne $prop.Value) {
            $prop.Value | Add-Member -NotePropertyName 'open' -NotePropertyValue $true -Force
        }
    }
}

function Save-ObsidianConfig {
    param(
        [Parameter(Mandatory)]$Config,
        [Parameter(Mandatory)][string]$ConfigFile
    )

    $folder = Split-Path -Parent $ConfigFile
    if (-not (Test-Path -LiteralPath $folder)) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
    }
    if (Test-Path -LiteralPath $ConfigFile -PathType Leaf) {
        Copy-Item -LiteralPath $ConfigFile -Destination "$ConfigFile.bak" -Force
    }

    $json = $Config | ConvertTo-Json -Depth 32 -Compress
    $temp = "$ConfigFile.tmp"
    $utf8NoBom = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText($temp, $json, $utf8NoBom)
    Move-Item -LiteralPath $temp -Destination $ConfigFile -Force
}

# ---------------------------------------------------------------------------
# Obsidian app
# ---------------------------------------------------------------------------

function Get-ObsidianExe {
    $settingsFile = Get-SettingsFile
    if (Test-Path -LiteralPath $settingsFile -PathType Leaf) {
        $settings = [System.IO.File]::ReadAllText($settingsFile) | ConvertFrom-Json
        if ($settings.PSObject.Properties['obsidianPath'] -and $settings.obsidianPath -and
            (Test-Path -LiteralPath $settings.obsidianPath -PathType Leaf)) {
            return [string]$settings.obsidianPath
        }
    }
    if ($Script:IsWindowsOS) { return Find-ObsidianFromProtocolHandler }
    return $null
}

function Get-ObsidianProcesses {
    # Always returns an array. Callers must wrap the call in @() as well,
    # because PowerShell unrolls arrays that leave a function.
    return @(Get-Process -Name 'Obsidian' -ErrorAction SilentlyContinue)
}

function Test-ObsidianRunning {
    return (@(Get-ObsidianProcesses).Count -gt 0)
}

function Stop-Obsidian {
    $deadline = (Get-Date).AddSeconds($Script:StopTimeoutSeconds)
    while ((Test-ObsidianRunning) -and (Get-Date) -lt $deadline) {
        foreach ($process in @(Get-ObsidianProcesses)) {
            if ($process.MainWindowHandle -ne [IntPtr]::Zero) {
                [void]$process.CloseMainWindow()
            }
        }
        Start-Sleep -Milliseconds 500
    }
    $left = @(Get-ObsidianProcesses)
    if ($left.Count -gt 0) {
        $left | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 800
    }
}

function Start-ObsidianVault {
    param(
        [string]$ObsidianExe,
        [Parameter(Mandatory)][string]$VaultId
    )

    $uri = "obsidian://open?vault=$VaultId"
    if ($ObsidianExe -and (Test-Path -LiteralPath $ObsidianExe -PathType Leaf)) {
        Start-Process -FilePath $ObsidianExe -ArgumentList "`"$uri`""
    }
    else {
        Start-Process -FilePath $uri
    }
}

# ---------------------------------------------------------------------------
# Dialogs and logging
# ---------------------------------------------------------------------------

function Write-VaultLog {
    param([string]$Message)
    try {
        $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $Message
        Add-Content -LiteralPath (Get-LogFile) -Value $line -Encoding UTF8
    }
    catch {
        Write-Verbose "Could not write the log: $_"
    }
}

function Show-Message {
    param(
        [Parameter(Mandatory)][string]$Text,
        [ValidateSet('Info', 'Error')][string]$Kind = 'Info'
    )
    if ($Quiet -or -not $Script:IsWindowsOS) { Write-Host $Text; return }
    Add-Type -AssemblyName System.Windows.Forms
    $icon = if ($Kind -eq 'Error') { 'Error' } else { 'Information' }
    [void][System.Windows.Forms.MessageBox]::Show($Text, $Script:AppTitle, 'OK', $icon)
}

function Confirm-Action {
    param([Parameter(Mandatory)][string]$Text)
    if ($Quiet -or -not $Script:IsWindowsOS) { return $true }
    Add-Type -AssemblyName System.Windows.Forms
    $answer = [System.Windows.Forms.MessageBox]::Show($Text, $Script:AppTitle, 'YesNo', 'Question')
    return ($answer -eq [System.Windows.Forms.DialogResult]::Yes)
}

# ---------------------------------------------------------------------------
# Main flow
# ---------------------------------------------------------------------------

function Invoke-OpenAsVault {
    param([Parameter(Mandatory)][string]$RawPath)

    $vaultPath = ConvertTo-VaultPath -RawPath $RawPath
    if (-not (Test-Path -LiteralPath $vaultPath -PathType Container)) {
        throw "This folder could not be found:`n$vaultPath"
    }
    if (Test-DriveRoot -VaultPath $vaultPath) {
        $question = "You are about to open the whole drive $vaultPath as a vault.`n`n" +
        'Obsidian will scan every file on it, which can be slow. Continue?'
        if (-not (Confirm-Action -Text $question)) { return }
    }

    $configFile = Get-ObsidianConfigFile
    $obsidianExe = Get-ObsidianExe
    $config = Read-ObsidianConfig -ConfigFile $configFile

    $vaultId = Find-VaultId -Config $config -VaultPath $vaultPath
    if ($vaultId) {
        Write-VaultLog "Opening known vault $vaultId  $vaultPath"
        Start-ObsidianVault -ObsidianExe $obsidianExe -VaultId $vaultId
        return
    }

    $reopenIds = @()
    if (Test-ObsidianRunning) {
        $question = "Obsidian needs a quick restart to add this new vault:`n$vaultPath`n`n" +
        'Your notes are saved automatically. Restart Obsidian now?'
        if (-not (Confirm-Action -Text $question)) { return }
        $reopenIds = Get-OpenVaultIds -Config $config
        Stop-Obsidian
        $config = Read-ObsidianConfig -ConfigFile $configFile
    }

    $vaultId = Add-Vault -Config $config -VaultPath $vaultPath
    Set-VaultsOpen -Config $config -Ids $reopenIds
    Save-ObsidianConfig -Config $config -ConfigFile $configFile
    Write-VaultLog "Added new vault $vaultId  $vaultPath"
    Start-ObsidianVault -ObsidianExe $obsidianExe -VaultId $vaultId
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        if (-not $Path) { throw 'No folder was given.' }
        Invoke-OpenAsVault -RawPath $Path
    }
    catch {
        Write-VaultLog "ERROR  $($_.Exception.Message)"
        Show-Message -Kind Error -Text ("Could not open the folder as a vault.`n`n" + $_.Exception.Message)
        exit 1
    }
}
