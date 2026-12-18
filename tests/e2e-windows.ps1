# Windows end-to-end test: Install.bat, the real right-click command, open-vault.ps1, Uninstall.bat.
# Uses throw-away APPDATA / LOCALAPPDATA folders and a stand-in Obsidian.exe,
# so your real Obsidian settings are never touched.
# Run with Windows PowerShell:  powershell -ExecutionPolicy Bypass -File tests\e2e-windows.ps1

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$sandbox = Join-Path ([System.IO.Path]::GetTempPath()) ("oav-e2e-{0}" -f [guid]::NewGuid().ToString('N').Substring(0, 8))
$env:APPDATA = Join-Path $sandbox 'Roaming'
$env:LOCALAPPDATA = Join-Path $sandbox 'Local'
$env:OAV_NO_PAUSE = '1'
New-Item -ItemType Directory -Path $env:APPDATA, $env:LOCALAPPDATA -Force | Out-Null

$configFile = Join-Path $env:APPDATA 'obsidian\obsidian.json'
$installDir = Join-Path $env:LOCALAPPDATA 'OpenAsVault'
$menuKeys = @(
    'HKCU:\Software\Classes\Directory\shell\OpenAsObsidianVault',
    'HKCU:\Software\Classes\Directory\Background\shell\OpenAsObsidianVault'
)

function Pass([string]$Text) { Write-Host "  PASS  $Text" -ForegroundColor Green }
function Fail([string]$Text) { throw "FAIL  $Text" }

function Get-VaultId([string]$Path) {
    if (-not (Test-Path -LiteralPath $configFile)) { return $null }
    $config = [System.IO.File]::ReadAllText($configFile) | ConvertFrom-Json
    foreach ($entry in @($config.vaults.PSObject.Properties)) {
        if ($entry.Value.path -eq $Path) { return $entry.Name }
    }
    return $null
}

function Wait-ForVault([string]$Path) {
    for ($i = 0; $i -lt 60; $i++) {
        $id = Get-VaultId $Path
        if ($id) { return $id }
        Start-Sleep -Milliseconds 500
    }
    return $null
}

Write-Host 'Windows end-to-end test'
if (Get-Process -Name 'Obsidian' -ErrorAction SilentlyContinue) {
    throw 'Obsidian is running. Close it first: this test would restart it.'
}
foreach ($key in $menuKeys) {
    if (Test-Path -LiteralPath $key) {
        throw 'Open as Vault is installed on this PC. Run Uninstall.bat first, then run this test.'
    }
}
try {
    # Stand-in for Obsidian.exe: a harmless system tool that exits at once.
    $fakeObsidian = Join-Path $sandbox 'Obsidian App\Obsidian.exe'
    New-Item -ItemType Directory -Path (Split-Path $fakeObsidian) -Force | Out-Null
    Copy-Item (Join-Path $env:SystemRoot 'System32\where.exe') $fakeObsidian

    # 1. Install with one double-click (the .bat file)
    & "$repo\windows\Install.bat" -ObsidianPath $fakeObsidian -Quiet
    if ($LASTEXITCODE -ne 0) { Fail "Install.bat exited with $LASTEXITCODE" }
    foreach ($key in $menuKeys) {
        if (-not (Test-Path -LiteralPath "$key\command")) { Fail "menu key missing: $key" }
        if ((Get-Item -LiteralPath $key).GetValue('') -ne 'Open as Obsidian Vault') { Fail 'wrong menu text' }
    }
    foreach ($file in @('open-vault.ps1', 'find-obsidian.ps1', 'launcher.vbs', 'settings.json')) {
        if (-not (Test-Path -LiteralPath (Join-Path $installDir $file))) { Fail "missing $file" }
    }
    Pass 'Install.bat added both menu entries and the helper files'

    # 2. Run the exact command Explorer runs, on a new folder with spaces, unicode and a trailing "\"
    $bengali = [string][char]0x0998 + [char]0x09B0
    $newFolder = Join-Path $sandbox "My Notes $bengali"
    New-Item -ItemType Directory -Path $newFolder | Out-Null
    $command = (Get-Item -LiteralPath "$($menuKeys[1])\command").GetValue('')
    $explorerCall = $command.Replace('%V', "$newFolder\")
    $process = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c `"$explorerCall`"" -PassThru -WindowStyle Hidden
    $process.WaitForExit()
    $newId = Wait-ForVault $newFolder
    if (-not $newId) { Fail 'right-click command did not register the folder' }
    if ($newId -notmatch '^[0-9a-f]{16}$') { Fail "bad vault id $newId" }
    Pass "right-click command registered a new folder (id $newId)"

    # 3. A known vault is opened without changing obsidian.json
    $before = [System.IO.File]::ReadAllText($configFile)
    & (Join-Path $installDir 'open-vault.ps1') -Path $newFolder -Quiet
    if ([System.IO.File]::ReadAllText($configFile) -ne $before) { Fail 'obsidian.json changed for a known vault' }
    Pass 'known vault opened without touching obsidian.json'

    # 4. Other Obsidian settings survive
    $json = [System.IO.File]::ReadAllText($configFile) | ConvertFrom-Json
    $json | Add-Member -NotePropertyName 'updateDisabled' -NotePropertyValue $true -Force
    [System.IO.File]::WriteAllText($configFile, ($json | ConvertTo-Json -Depth 10 -Compress))
    $second = Join-Path $sandbox 'Second'
    New-Item -ItemType Directory -Path $second | Out-Null
    & (Join-Path $installDir 'open-vault.ps1') -Path $second -Quiet
    $after = [System.IO.File]::ReadAllText($configFile) | ConvertFrom-Json
    if ($after.updateDisabled -ne $true) { Fail 'other settings were lost' }
    if (-not (Get-VaultId $second)) { Fail 'second folder not registered' }
    if (-not (Test-Path -LiteralPath "$configFile.bak")) { Fail 'no backup written' }
    Pass 'second vault added, other settings kept, backup written'

    # 5. Uninstall with one double-click
    & "$repo\windows\Uninstall.bat"
    if ($LASTEXITCODE -ne 0) { Fail "Uninstall.bat exited with $LASTEXITCODE" }
    foreach ($key in $menuKeys) { if (Test-Path -LiteralPath $key) { Fail "menu key left: $key" } }
    if (Test-Path -LiteralPath $installDir) { Fail 'helper files left behind' }
    if (-not (Test-Path -LiteralPath $configFile)) { Fail 'uninstall touched obsidian.json' }
    Pass 'Uninstall.bat removed everything and kept the vault list'

    Write-Host 'All Windows end-to-end checks passed.' -ForegroundColor Green
}
finally {
    foreach ($key in $menuKeys) { Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $sandbox -Recurse -Force -ErrorAction SilentlyContinue
}
