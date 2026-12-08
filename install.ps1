# ==============================================================================
#   Kaz Programming Language v1.7.0-stable — Official Windows x64 Installer
#   Copyright (c) 2026 Armando Soares. All rights reserved.
# ==============================================================================
$ErrorActionPreference = "Stop"

$KazVersion = "1.7.0-stable"
$ZipName    = "kaz-1.7.0-windows-x86_64.zip"
$InstallRoot = Join-Path $env:USERPROFILE ".kaz"
$BinDir      = Join-Path $InstallRoot "bin"
$LibDir      = Join-Path $InstallRoot "lib"
$StdlibDir   = Join-Path $InstallRoot "stdlib"

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "     Kaz Programming Language — Official Installer      " -ForegroundColor Cyan
Write-Host "                 Version $KazVersion                    " -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

$scriptDir = $PSScriptRoot
if (-not $scriptDir -and $MyInvocation.MyCommand.Path) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}

$tmpDir  = $null
$pkgRoot = $null

try {
    if ($scriptDir -and (Test-Path (Join-Path $scriptDir "bin\kaz.exe"))) {
        $pkgRoot = $scriptDir
        Write-Host "Local release archive detected: $pkgRoot" -ForegroundColor Gray
    } else {
        $tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("kaz_install_" + [System.Guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        $zipPath = Join-Path $tmpDir $ZipName

        $urls = @(
            "https://github.com/kazlang/kaz/releases/download/v$KazVersion/$ZipName",
            "https://github.com/kazlang/kaz/releases/latest/download/$ZipName",
            "https://kazlang.xyz/$ZipName"
        )

        $downloaded = $false
        foreach ($url in $urls) {
            try {
                Write-Host "Downloading $ZipName from $url..." -ForegroundColor White
                Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
                $downloaded = $true
                break
            } catch {
                Write-Host "  Mirror unavailable, trying next..." -ForegroundColor DarkYellow
            }
        }

        if (-not $downloaded) {
            throw "Failed to download $ZipName. Download manually from https://github.com/kazlang/kaz/releases"
        }

        Expand-Archive -Path $zipPath -DestinationPath $tmpDir -Force
        $foundExe = Get-ChildItem -Path $tmpDir -Recurse -Filter "kaz.exe" | Where-Object { $_.Directory.Name -eq "bin" } | Select-Object -First 1
        if (-not $foundExe) {
            throw "Extracted archive does not contain bin\kaz.exe."
        }
        $pkgRoot = Split-Path -Parent $foundExe.Directory.FullName
    }

    # Stop running processes before overwriting
    foreach ($proc in @("kaz", "kaz-lsp", "kaz_ai")) {
        Get-Process -Name $proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }

    New-Item -ItemType Directory -Path $BinDir, $LibDir, $StdlibDir -Force | Out-Null

    foreach ($exe in @("kaz.exe", "kaz_ai.exe", "kaz-lsp.exe")) {
        $src = Join-Path $pkgRoot "bin\$exe"
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $BinDir $exe) -Force
            Write-Host "OK: Installed $BinDir\$exe" -ForegroundColor Green
        }
    }

    foreach ($lib in @("libkazrt_core.a", "libkazrt_ai.a", "libkazrt_db.a")) {
        $src = Join-Path $pkgRoot "lib\$lib"
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $LibDir $lib) -Force
            Write-Host "OK: Installed $LibDir\$lib" -ForegroundColor Green
        }
    }

    $srcStdlib = Join-Path $pkgRoot "stdlib"
    if (Test-Path $srcStdlib) {
        if (Test-Path $StdlibDir) { Remove-Item -Path $StdlibDir -Recurse -Force }
        Copy-Item -Path $srcStdlib -Destination $StdlibDir -Recurse -Force
        Write-Host "OK: Installed stdlib in $StdlibDir" -ForegroundColor Green
    }

    # Configure User KAZ_HOME and PATH permanently
    [Environment]::SetEnvironmentVariable("KAZ_HOME", $InstallRoot, [EnvironmentVariableTarget]::User)
    $env:KAZ_HOME = $InstallRoot

    $userPath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::User)
    if (-not $userPath) { $userPath = "" }
    $parts = $userPath.Split(';', [System.StringSplitOptions]::RemoveEmptyEntries) | Where-Object {
        $p = $_.TrimEnd('\', '/')
        $p -ne $BinDir -and $p -ne $InstallRoot
    }
    $newPath = ($parts + $BinDir) -join ';'
    [Environment]::SetEnvironmentVariable("Path", $newPath, [EnvironmentVariableTarget]::User)
    $env:Path = "$BinDir;$env:Path"
    Write-Host "OK: Configured KAZ_HOME and User PATH." -ForegroundColor Green

    # Install VS Code / Lumina IDE extension if present
    $extSrc = Join-Path $pkgRoot "editors\vscode"
    if (-not (Test-Path $extSrc) -and $scriptDir) {
        $extSrc = Join-Path $scriptDir "editors\vscode"
    }
    if (Test-Path $extSrc) {
        $ideTargets = @(
            (Join-Path $env:USERPROFILE ".vscode\extensions\kaz-language"),
            (Join-Path $env:USERPROFILE ".vscode-insiders\extensions\kaz-language"),
            (Join-Path $env:USERPROFILE ".lumina-editor\extensions\kaz-language"),
            (Join-Path $env:USERPROFILE ".lumina-editor-dev\extensions\kaz-language")
        )
        foreach ($ide in $ideTargets) {
            $rootEditor = Split-Path -Parent (Split-Path -Parent $ide)
            if (Test-Path $rootEditor) {
                if (Test-Path $ide) { Remove-Item -Path $ide -Recurse -Force }
                New-Item -ItemType Directory -Path $ide -Force | Out-Null
                Copy-Item -Path (Join-Path $extSrc "*") -Destination $ide -Recurse -Force
                Write-Host "OK: IDE extension installed in $ide" -ForegroundColor Green
            }
        }
    }

    Write-Host ""
    Write-Host "Verifying installation..." -ForegroundColor White
    $ver = & (Join-Path $BinDir "kaz.exe") --version
    Write-Host "OK: $ver" -ForegroundColor Green

    Write-Host ""
    Write-Host "========================================================" -ForegroundColor Green
    Write-Host "  Kaz $KazVersion installed successfully!" -ForegroundColor Green
    Write-Host "  Restart your terminal and run: kaz --help" -ForegroundColor White
    Write-Host "========================================================" -ForegroundColor Green
} finally {
    if ($tmpDir -and (Test-Path $tmpDir)) {
        Remove-Item -Path $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
