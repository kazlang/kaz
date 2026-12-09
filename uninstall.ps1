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
$envKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
if ($null -ne $envKey) {
    try {
        $rawObj = $envKey.GetValue("Path", $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -ne $rawObj) {
            $kind = [Microsoft.Win32.RegistryValueKind]::ExpandString
            try { $kind = $envKey.GetValueKind("Path") } catch { }
            $entries = New-Object 'System.Collections.Generic.List[string]'
            $removed = $false
            foreach ($part in ([string]$rawObj -split ';')) {
                $t = $part.Trim()
                if ($t.Length -eq 0) { continue }
                $p = $t.TrimEnd('\', '/')
                if ($p -like "*\.kaz\bin" -or $p -like "*\.kaz" -or $p -like "*\AppData\Local\Kaz\bin" -or $p -like "*\AppData\Local\Kaz") {
                    $removed = $true
                    continue
                }
                $entries.Add($t)
            }
            if ($removed) {
                $envKey.SetValue("Path", [string]::Join(';', $entries.ToArray()), $kind)
            }
            Write-Host "  OK: Removed Kaz from User PATH (other entries preserved) and cleared KAZ_HOME." -ForegroundColor Green
        }
    } finally {
        $envKey.Close()
    }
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
