# DGRenameExterminator installer (mod only)
# Copies the mod into <Game>\RaccoonGame\Binaries\Win64\ue4ss\Mods\ and enables it.
# UE4SS must already be installed - this package does NOT include the runtime.
#
# Run by double-clicking install.bat, or:
#   powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1

param(
    [string]$GameWin64 = "",
    [switch]$Force
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "=== DGRenameExterminator installer ===" -ForegroundColor Cyan
Write-Host ""

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $here
$modSrc = Join-Path $repoRoot "mod"
if (-not (Test-Path $modSrc)) {
    Write-Host "ERROR: 'mod' folder not found next to the installer folder." -ForegroundColor Red
    Write-Host "       Make sure you extracted the whole zip." -ForegroundColor Red
    exit 1
}

# ---------- locate the game ----------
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

    if ($steamPath) {
        $candidates.Add((Join-Path $steamPath "steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64"))
    }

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

Write-Host "Looking for Dumpster Gang..." -ForegroundColor DarkGray
if ($GameWin64 -ne "") {
    if (-not (Test-Path (Join-Path $GameWin64 "RaccoonGame-Win64-Shipping.exe"))) {
        Write-Host "ERROR: RaccoonGame-Win64-Shipping.exe not found in: $GameWin64" -ForegroundColor Red
        exit 1
    }
} else {
    $GameWin64 = Find-GameWin64
}

if (-not $GameWin64) {
    Write-Host "ERROR: Could not locate the game automatically." -ForegroundColor Red
    Write-Host "       Run again with the path, e.g.:" -ForegroundColor Yellow
    Write-Host '       install.bat -GameWin64 "D:\Steam\steamapps\common\Dumpster Gang\RaccoonGame\Binaries\Win64"' -ForegroundColor Yellow
    exit 1
}
Write-Host "Game folder: $GameWin64" -ForegroundColor Green

# ---------- UE4SS check ----------
$ue4ssDir = Join-Path $GameWin64 "ue4ss"
$modsDir  = Join-Path $ue4ssDir "Mods"
if (-not (Test-Path $modsDir)) {
    Write-Host ""
    Write-Host "ERROR: UE4SS is not installed for this game." -ForegroundColor Red
    Write-Host "       This package only contains the text-rename mod, not the UE4SS runtime." -ForegroundColor Yellow
    Write-Host "       Install UE4SS first: https://github.com/UE4SS-RE/RE-UE4SS/releases" -ForegroundColor Yellow
    Write-Host "       (unzip it into the same Win64 folder, so you get ue4ss\UE4SS.dll + dwmapi.dll)" -ForegroundColor Yellow
    exit 1
}
Write-Host "UE4SS found: $ue4ssDir" -ForegroundColor Green

# ---------- game running? ----------
$proc = Get-Process RaccoonGame-Win64-Shipping -ErrorAction SilentlyContinue
if ($proc) {
    if ($Force) {
        Write-Host "Game is running - stopping it (-Force)." -ForegroundColor Yellow
        $proc | Stop-Process -Force
        Start-Sleep -Seconds 3
    } else {
        Write-Host ""
        Write-Host "ERROR: Dumpster Gang is running. Close the game first." -ForegroundColor Red
        Write-Host "       Or run: install.bat -Force" -ForegroundColor Yellow
        exit 1
    }
}

# ---------- copy ----------
$dest = Join-Path $modsDir "DGRenameExterminator"
Write-Host ""
Write-Host "Installing to: $dest" -ForegroundColor DarkGray
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Copy-Item $modSrc $dest -Recurse -Force
Write-Host "Copied $((Get-ChildItem $dest -Recurse -File).Count) file(s)." -ForegroundColor Green

# ---------- mods.txt ----------
$modsTxt = Join-Path $modsDir "mods.txt"
$line = "DGRenameExterminator : 1"
if (Test-Path $modsTxt) {
    $raw = Get-Content $modsTxt -Raw
    if ($raw -notmatch 'DGRenameExterminator') {
        Copy-Item $modsTxt "$modsTxt.bak" -Force
        $raw = $raw.TrimEnd() + "`r`n" + $line + "`r`n"
        [System.IO.File]::WriteAllText($modsTxt, $raw, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "Added DGRenameExterminator to mods.txt" -ForegroundColor Green
    } else {
        Write-Host "mods.txt already lists the mod." -ForegroundColor DarkGray
    }
}

# ---------- verify ----------
Write-Host ""
Write-Host "=== result ===" -ForegroundColor Cyan
$ok = $true
foreach ($rel in @("enabled.txt", "Scripts\main.lua", "Scripts\config.lua")) {
    $p = Join-Path $dest $rel
    if (Test-Path $p) {
        Write-Host ("  {0,-24} OK" -f $rel) -ForegroundColor Green
    } else {
        Write-Host ("  {0,-24} MISSING" -f $rel) -ForegroundColor Red
        $ok = $false
    }
}

if (-not $ok) { exit 1 }

Write-Host ""
Write-Host "Start the game. Then look in ue4ss\UE4SS.log for:" -ForegroundColor Cyan
Write-Host "  [DGRenameExterminator] loaded. '..." -ForegroundColor Gray
Write-Host "  [DGRenameExterminator] RENAMED [..]: ...  =>  ..." -ForegroundColor Gray
Write-Host ""
Write-Host "To change the words, edit:" -ForegroundColor Cyan
Write-Host "  $dest\Scripts\config.lua" -ForegroundColor Gray
Write-Host ""

# ---- keep the window open so a double-click failure is readable ----
if ($Host.Name -eq 'ConsoleHost') {
    Write-Host ""
    Write-Host "Press Enter to close..." -ForegroundColor DarkGray
    Read-Host | Out-Null
}
