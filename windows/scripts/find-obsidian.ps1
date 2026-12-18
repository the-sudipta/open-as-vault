<#
.SYNOPSIS
    Finds Obsidian.exe on this computer.

.DESCRIPTION
    Dot-source this file, then call Find-ObsidianExe. It checks, in order:
      1. the obsidian:// link handler that Obsidian registers on first start
      2. the usual install folders
      3. the "Apps & features" uninstall entries
      4. Start Menu shortcuts
    It returns the full path, or $null when nothing is found.
#>

function Get-ExeFromCommand {
    param([string]$Command)

    if (-not $Command) { return $null }
    $text = $Command.Trim()
    if ($text.StartsWith('"')) {
        $end = $text.IndexOf('"', 1)
        if ($end -gt 1) { return $text.Substring(1, $end - 1) }
        return $null
    }
    $match = [regex]::Match($text, '^(.+?\.exe)', 'IgnoreCase')
    if ($match.Success) { return $match.Groups[1].Value }
    return $null
}

function Test-ObsidianExe {
    param([string]$Candidate)

    if (-not $Candidate) { return $false }
    $expanded = [Environment]::ExpandEnvironmentVariables($Candidate.Trim().Trim('"'))
    if (-not (Test-Path -LiteralPath $expanded -PathType Leaf)) { return $false }
    return ([System.IO.Path]::GetFileName($expanded) -like 'Obsidian*.exe')
}

function Get-RegistryDefaultValue {
    param([string]$Key)
    try { return (Get-Item -LiteralPath $Key -ErrorAction Stop).GetValue('') }
    catch { return $null }
}

function Find-ObsidianFromProtocolHandler {
    foreach ($key in @('HKCU:\Software\Classes\obsidian\shell\open\command',
            'Registry::HKEY_CLASSES_ROOT\obsidian\shell\open\command')) {
        $exe = Get-ExeFromCommand -Command (Get-RegistryDefaultValue -Key $key)
        if (Test-ObsidianExe -Candidate $exe) { return $exe }
    }
    return $null
}

function Find-ObsidianInCommonFolders {
    $folders = @($env:LOCALAPPDATA, $env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ }
    foreach ($folder in $folders) {
        foreach ($relative in @('Programs\Obsidian\Obsidian.exe', 'Obsidian\Obsidian.exe')) {
            $candidate = Join-Path $folder $relative
            if (Test-ObsidianExe -Candidate $candidate) { return $candidate }
        }
    }
    return $null
}

function Find-ObsidianFromUninstallEntries {
    $roots = @(
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($root in $roots) {
        $entries = Get-ItemProperty -Path $root -ErrorAction SilentlyContinue |
            Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -like 'Obsidian*' }
        foreach ($entry in @($entries)) {
            if ($entry.PSObject.Properties['DisplayIcon']) {
                $icon = ([string]$entry.DisplayIcon -split ',')[0]
                if (Test-ObsidianExe -Candidate $icon) { return $icon.Trim('"') }
            }
            if ($entry.PSObject.Properties['InstallLocation'] -and $entry.InstallLocation) {
                $candidate = Join-Path ([string]$entry.InstallLocation).Trim('"') 'Obsidian.exe'
                if (Test-ObsidianExe -Candidate $candidate) { return $candidate }
            }
        }
    }
    return $null
}

function Find-ObsidianFromStartMenu {
    $menus = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
    ) | Where-Object { Test-Path -LiteralPath $_ }
    $shell = New-Object -ComObject WScript.Shell
    foreach ($menu in $menus) {
        $links = Get-ChildItem -LiteralPath $menu -Filter 'Obsidian*.lnk' -Recurse -ErrorAction SilentlyContinue
        foreach ($link in @($links)) {
            $target = $shell.CreateShortcut($link.FullName).TargetPath
            if (Test-ObsidianExe -Candidate $target) { return $target }
        }
    }
    return $null
}

function Find-ObsidianExe {
    $finders = @(
        'Find-ObsidianFromProtocolHandler',
        'Find-ObsidianInCommonFolders',
        'Find-ObsidianFromUninstallEntries',
        'Find-ObsidianFromStartMenu'
    )
    foreach ($finder in $finders) {
        $found = $null
        try { $found = & $finder } catch { $found = $null }
        if ($found) { return [System.IO.Path]::GetFullPath($found) }
    }
    return $null
}
