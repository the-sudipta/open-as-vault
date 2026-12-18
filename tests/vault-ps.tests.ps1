# Unit tests for windows/scripts/open-vault.ps1 (vault list logic).
# Run with Windows PowerShell or PowerShell 7:  pwsh -File tests/vault-ps.tests.ps1

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $repo 'windows/scripts/open-vault.ps1')

$Script:Failures = 0
function Assert-True {
    param([bool]$Condition, [string]$Name)
    if ($Condition) { Write-Host "  PASS  $Name" }
    else { Write-Host "  FAIL  $Name" -ForegroundColor Red; $Script:Failures++ }
}

$sandbox = Join-Path ([System.IO.Path]::GetTempPath()) ("oav-ps-{0}" -f [guid]::NewGuid())
New-Item -ItemType Directory -Path $sandbox | Out-Null
try {
    $config = Join-Path $sandbox 'obsidian.json'
    Copy-Item (Join-Path $PSScriptRoot 'fixtures/obsidian.json') $config
    $data = Read-ObsidianConfig -ConfigFile $config

    Assert-True ((Find-VaultId -Config $data -VaultPath '/notes/Work/') -eq '1111111111111111') 'finds a known vault with a trailing slash'
    Assert-True ($null -eq (Find-VaultId -Config $data -VaultPath '/notes/Other')) 'unknown folder is not found'
    $open = @(Get-OpenVaultIds -Config $data)
    Assert-True (($open.Count -eq 1) -and ($open[0] -eq '1111111111111111')) 'lists open vaults'

    $bengali = [string][char]0x0998 + [char]0x09B0
    $newPath = Join-Path $sandbox "New Notes $bengali"
    $id = Add-Vault -Config $data -VaultPath $newPath
    Set-VaultsOpen -Config $data -Ids @('2222222222222222')
    Save-ObsidianConfig -Config $data -ConfigFile $config

    $saved = [System.IO.File]::ReadAllText($config) | ConvertFrom-Json
    Assert-True ($id -match '^[0-9a-f]{16}$') 'new id is 16 hex characters'
    Assert-True ($saved.vaults.$id.path -eq $newPath) 'new vault path saved (unicode + spaces)'
    Assert-True ($saved.vaults.$id.ts -gt 1600000000000) 'timestamp is in milliseconds'
    Assert-True ($saved.vaults.'2222222222222222'.open -eq $true) 'previously open vault marked open again'
    Assert-True ($saved.updateDisabled -eq $true -and $saved.frame -eq 'hidden') 'other settings are kept'
    Assert-True (Test-Path "$config.bak") 'backup written'
    $bytes = [System.IO.File]::ReadAllBytes($config)
    Assert-True (-not ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB)) 'file is UTF-8 without BOM'

    $missing = Join-Path $sandbox 'nothing/obsidian.json'
    $fresh = Read-ObsidianConfig -ConfigFile $missing
    [void](Add-Vault -Config $fresh -VaultPath '/x')
    Save-ObsidianConfig -Config $fresh -ConfigFile $missing
    Assert-True (@(([System.IO.File]::ReadAllText($missing) | ConvertFrom-Json).vaults.PSObject.Properties).Count -eq 1) 'creates obsidian.json when missing'

    Set-Content -LiteralPath $config -Value '' -NoNewline
    Assert-True (@((Read-ObsidianConfig -ConfigFile $config).vaults.PSObject.Properties).Count -eq 0) 'empty file gives an empty vault list'

    Assert-True ((Get-ExeFromCommand '"E:\Apps\Obsidian\Obsidian.exe" "%1"') -eq 'E:\Apps\Obsidian\Obsidian.exe') 'reads exe from quoted handler'
    Assert-True ((Get-ExeFromCommand 'C:\Obsidian\Obsidian.exe %1') -eq 'C:\Obsidian\Obsidian.exe') 'reads exe from unquoted handler'
    Assert-True ((Test-ObsidianRunning) -is [bool]) 'checks for a running Obsidian without errors'
    Assert-True ((ConvertTo-VaultPath -RawPath "`"$sandbox/`"") -eq $sandbox) 'strips quotes and trailing slash'
}
finally {
    Remove-Item -LiteralPath $sandbox -Recurse -Force
}

if ($Script:Failures -gt 0) { Write-Host "$Script:Failures test(s) failed" -ForegroundColor Red; exit 1 }
Write-Host 'All PowerShell unit tests passed.'
