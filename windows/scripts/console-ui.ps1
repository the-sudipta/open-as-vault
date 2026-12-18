<#
.SYNOPSIS
    Small helpers for friendly, colored installer output.
#>

function Get-OavVersion {
    foreach ($relative in @('..\VERSION', '..\..\VERSION')) {
        $file = Join-Path $PSScriptRoot $relative
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            return ([System.IO.File]::ReadAllText($file)).Trim()
        }
    }
    return 'dev'
}

function Write-Banner {
    param([Parameter(Mandatory)][string]$Subtitle)

    $version = Get-OavVersion
    Write-Host ''
    Write-Host '   +--------------------------------------------+' -ForegroundColor DarkMagenta
    Write-Host '   |                                            |' -ForegroundColor DarkMagenta
    Write-Host '   |       ' -ForegroundColor DarkMagenta -NoNewline
    Write-Host 'Open as Vault for Obsidian' -ForegroundColor Magenta -NoNewline
    Write-Host '           |' -ForegroundColor DarkMagenta
    Write-Host ('   |       {0,-37}|' -f "v$version  -  $Subtitle") -ForegroundColor DarkMagenta
    Write-Host '   |                                            |' -ForegroundColor DarkMagenta
    Write-Host '   +--------------------------------------------+' -ForegroundColor DarkMagenta
    Write-Host ''
}

function Write-Step {
    param([Parameter(Mandatory)][string]$Text)
    Write-Host '   > ' -ForegroundColor Cyan -NoNewline
    Write-Host $Text
}

function Write-Done {
    param([Parameter(Mandatory)][string]$Text)
    Write-Host '   [OK] ' -ForegroundColor Green -NoNewline
    Write-Host $Text
}

function Write-Note {
    param([Parameter(Mandatory)][string]$Text)
    Write-Host '   [i] ' -ForegroundColor Yellow -NoNewline
    Write-Host $Text
}

function Write-Failure {
    param([Parameter(Mandatory)][string]$Text)
    Write-Host ''
    Write-Host '   [X] ' -ForegroundColor Red -NoNewline
    Write-Host $Text -ForegroundColor Red
}
