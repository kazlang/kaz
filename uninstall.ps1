# ==============================================================================
#   Kaz Programming Language — Official Windows Uninstaller
#   Copyright (c) 2026 Armando Soares. All rights reserved.
# ==============================================================================
$ErrorActionPreference = "Continue"

Write-Host "========================================================" -ForegroundColor Yellow
Write-Host "     Kaz Programming Language — Official Uninstaller    " -ForegroundColor Yellow
Write-Host "========================================================" -ForegroundColor Yellow
Write-Host ""

Write-Host "[1/4] Stopping running Kaz processes..." -ForegroundColor White
foreach ($proc in @("kaz", "kaz-lsp", "kaz_ai")) {
    Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Milliseconds 300
Write-Host "  OK: No active Kaz processes." -ForegroundColor Green

Write-Host "`n[2/4] Removing Kaz installation directories..." -ForegroundColor White
$dirsToRemove = @(
    (Join-Path $env:USERPROFILE ".kaz"),
    (Join-Path $env:LOCALAPPDATA "Kaz")
)
foreach ($d in $dirsToRemove) {
    if (Test-Path $d) {
        Remove-Item -Path $d -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  OK: Removed $d" -ForegroundColor Green
    }
}

Write-Host "`n[3/4] Cleaning User PATH and KAZ_HOME..." -ForegroundColor White
[Environment]::SetEnvironmentVariable("KAZ_HOME", $null, [EnvironmentVariableTarget]::User)
$userPath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::User)
if ($userPath) {
    $cleanPaths = $userPath.Split(';', [System.StringSplitOptions]::RemoveEmptyEntries) | Where-Object {
        $p = $_.TrimEnd('\', '/')
        $p -notlike "*\.kaz*" -and $p -notlike "*\AppData\Local\Kaz*"
    }
    [Environment]::SetEnvironmentVariable("Path", ($cleanPaths -join ';'), [EnvironmentVariableTarget]::User)
    Write-Host "  OK: Cleaned User PATH and removed KAZ_HOME." -ForegroundColor Green
}

Write-Host "`n[4/4] Removing VS Code / Lumina IDE extensions..." -ForegroundColor White
$extDirs = @(
    (Join-Path $env:USERPROFILE ".vscode\extensions"),
    (Join-Path $env:USERPROFILE ".vscode-insiders\extensions"),
    (Join-Path $env:USERPROFILE ".lumina-editor\extensions"),
    (Join-Path $env:USERPROFILE ".lumina-editor-dev\extensions")
)
foreach ($dir in $extDirs) {
    if (Test-Path $dir) {
        Get-ChildItem -Path $dir -Directory -Filter "*kaz-language*" -ErrorAction SilentlyContinue | ForEach-Object {
            Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  OK: Removed $($_.FullName)" -ForegroundColor Green
        }
    }
}

Write-Host ""
Write-Host "========================================================" -ForegroundColor Green
Write-Host "  Kaz has been cleanly uninstalled." -ForegroundColor Green
Write-Host "========================================================" -ForegroundColor Green
