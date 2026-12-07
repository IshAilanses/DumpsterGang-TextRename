# DGRenameExterminator uninstaller
# Removes the mod folder and the mods.txt entry. Does not touch UE4SS itself.
#
# Run by double-clicking uninstall.bat, or:
#   powershell -NoProfile -ExecutionPolicy Bypass -File uninstall.ps1

param(
    [string]$GameWin64 = "",
    [switch]$Force
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "=== DGRenameExterminator uninstaller ===" -ForegroundColor Cyan
Write-Host ""

function Find-GameWin64 {
    $candidates = New-Object System.Collections.Generic.List[string]
    $vdfPaths = @(
        "C:\Program Files (x86)\Steam\steamapps\libraryfolders.vdf",
        "D:\Steam\steamapps\libraryfolders.vdf",
        "D:\App\Steam\steamapps\libraryfolders.vdf",
        "E:\Steam\steamapps\libraryfolders.vdf"
    )
    $steamPath = (Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
    if ($steamPath) { $vdfPaths += (Join-Path $steamPath "steamapps\libraryfolders.vdf") }
    foreach ($v in $vdfPaths) {
        if (Test-Path $v) {
            $raw = Get-Content $v -Raw
            foreach ($m in [regex]::Matches($raw, '"path"\s+"([^"]+)"')) {
                $lib = $m.Groups[1].Value -replace '\\\\', '\'
                $candidates.Add((Join-Path $lib "steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64"))
            }
        }
    }
    if ($steamPath) { $candidates.Add((Join-Path $steamPath "steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64")) }
    foreach ($d in @("C:", "D:", "E:", "F:", "G:")) {
        $candidates.Add("$d\Steam\steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64")
        $candidates.Add("$d\SteamLibrary\steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64")
        $candidates.Add("$d\App\Steam\steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64")
        $candidates.Add("$d\Program Files (x86)\Steam\steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64")
    }
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "RaccoonGame-Win64-Shipping.exe")) { return $c }
    }
    return $null
}

if ($GameWin64 -eq "") { $GameWin64 = Find-GameWin64 }
if (-not $GameWin64) {
    Write-Host "ERROR: Could not locate the game. Pass -GameWin64 explicitly." -ForegroundColor Red
    exit 1
}
Write-Host "Game folder: $GameWin64" -ForegroundColor Green

$proc = Get-Process RaccoonGame-Win64-Shipping -ErrorAction SilentlyContinue
if ($proc) {
    if ($Force) {
        Write-Host "Game is running - stopping it (-Force)." -ForegroundColor Yellow
        $proc | Stop-Process -Force
        Start-Sleep -Seconds 3
    } else {
        Write-Host "ERROR: Dumpster Gang is running. Close it first, or use -Force." -ForegroundColor Red
        exit 1
    }
}

$modsDir = Join-Path $GameWin64 "ue4ss\Mods"
$dest = Join-Path $modsDir "DGRenameExterminator"
if (Test-Path $dest) {
    Remove-Item $dest -Recurse -Force
    Write-Host "Removed mod folder." -ForegroundColor Green
} else {
    Write-Host "Mod folder not found (already removed?)." -ForegroundColor DarkGray
}

$modsTxt = Join-Path $modsDir "mods.txt"
if (Test-Path $modsTxt) {
    $raw = Get-Content $modsTxt -Raw
    if ($raw -match 'DGRenameExterminator') {
        Copy-Item $modsTxt "$modsTxt.bak" -Force
        $kept = @()
        foreach ($ln in ($raw -split "`r?`n")) {
            if ($ln -notmatch 'DGRenameExterminator') { $kept += $ln }
        }
        [System.IO.File]::WriteAllText($modsTxt, (($kept -join "`r`n").TrimEnd() + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "Removed entry from mods.txt" -ForegroundColor Green
    } else {
        Write-Host "mods.txt has no entry for this mod." -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "Done. Game is back to vanilla text." -ForegroundColor Cyan
Write-Host ""

if ($Host.Name -eq 'ConsoleHost') {
    Write-Host "Press Enter to close..." -ForegroundColor DarkGray
    Read-Host | Out-Null
}