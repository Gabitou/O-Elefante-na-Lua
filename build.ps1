<#
.SYNOPSIS
    O Elefante na Lua - Build & Package Script
.DESCRIPTION
    Compiles and packages the game for Windows (.zip), Debian (.deb), and RPM (.rpm).
    Excludes all development trace files from distribution packages.
.PARAMETER Target
    Build target: all, windows, linux, deb, rpm
#>
param(
    [string]$Target = "all"
)

$ErrorActionPreference = "Stop"

$BinaryName = "OElefanteNaLua"
$Version = "1.0.0"
$GoDir = "server"
$DistDir = "dist"
$ReleaseDir = Join-Path $DistDir "release"

$IncludeDirs = @("public", "src", "locales", "assets")

$ExcludeFiles = @("CLAUDE.md", "0_vision.md", "Makefile", "build.ps1")
$ExcludeDirs = @("server", "packaging", "dist", ".gemini", ".agent", ".git", ".vscode", ".idea")

function Write-Step($msg) { Write-Host "`n>> $msg" -ForegroundColor Cyan }
function Write-Ok($msg) { Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "[!!] $msg" -ForegroundColor Yellow }

function Clean {
    Write-Step "Limpando dist/..."
    if (Test-Path $DistDir) { Remove-Item -Recurse -Force $DistDir }
    New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null
    Write-Ok "Diretorio dist/ limpo."
}

function Copy-GameFiles($destDir) {
    foreach ($dir in $IncludeDirs) {
        $src = Join-Path (Get-Location) $dir
        if (Test-Path $src) {
            $dst = Join-Path $destDir $dir
            Copy-Item -Recurse -Force $src $dst
            Write-Host "   [DIR] $dir/" -ForegroundColor DarkGray
        }
    }
}

function Build-Windows {
    Write-Step "Compilando para Windows (amd64)..."
    $winDir = Join-Path $DistDir "windows"
    New-Item -ItemType Directory -Path $winDir -Force | Out-Null

    $env:GOOS = "windows"
    $env:GOARCH = "amd64"
    Push-Location $GoDir
    try {
        $outPath = Join-Path ".." (Join-Path $winDir "$BinaryName.exe")
        go build -ldflags="-H=windowsgui -s -w" -o $outPath main.go
        if ($LASTEXITCODE -ne 0) { throw "Falha ao compilar Windows." }
    }
    finally {
        Pop-Location
        Remove-Item Env:\GOOS -ErrorAction SilentlyContinue
        Remove-Item Env:\GOARCH -ErrorAction SilentlyContinue
    }
    Copy-GameFiles $winDir
    Write-Ok "Windows build: $winDir\$BinaryName.exe"
    return $winDir
}

function Build-Linux {
    Write-Step "Cross-compilando para Linux (amd64)..."
    $linDir = Join-Path $DistDir "linux"
    New-Item -ItemType Directory -Path $linDir -Force | Out-Null

    $env:GOOS = "linux"
    $env:GOARCH = "amd64"
    $env:CGO_ENABLED = "0"
    Push-Location $GoDir
    try {
        $outPath = Join-Path ".." (Join-Path $linDir $BinaryName)
        go build -ldflags="-s -w" -o $outPath main.go
        if ($LASTEXITCODE -ne 0) { throw "Falha ao compilar Linux." }
    }
    finally {
        Pop-Location
        Remove-Item Env:\GOOS -ErrorAction SilentlyContinue
        Remove-Item Env:\GOARCH -ErrorAction SilentlyContinue
        Remove-Item Env:\CGO_ENABLED -ErrorAction SilentlyContinue
    }
    Copy-GameFiles $linDir
    Write-Ok "Linux build: $linDir\$BinaryName"
    return $linDir
}

function Package-Windows {
    $winDir = Build-Windows
    Write-Step "Empacotando ZIP para Windows..."
    $zipPath = Join-Path $ReleaseDir "$BinaryName-$Version-win64.zip"
    if (Test-Path $zipPath) { Remove-Item $zipPath }
    Compress-Archive -Path (Join-Path $winDir "*") -DestinationPath $zipPath -Force
    Write-Ok "Pacote Windows: $zipPath"
}

function Package-Deb {
    $linDir = Build-Linux
    Write-Step "Montando estrutura .deb..."

    $debRoot = Join-Path $DistDir "deb"
    $debCtrl = Join-Path $debRoot "DEBIAN"
    $debLib = Join-Path (Join-Path (Join-Path $debRoot "usr") "lib") "elefante-na-lua"
    $debBin = Join-Path (Join-Path $debRoot "usr") "bin"
    $debApp = Join-Path (Join-Path (Join-Path $debRoot "usr") "share") "applications"

    New-Item -ItemType Directory -Path $debCtrl -Force | Out-Null
    New-Item -ItemType Directory -Path $debLib  -Force | Out-Null
    New-Item -ItemType Directory -Path $debBin  -Force | Out-Null
    New-Item -ItemType Directory -Path $debApp  -Force | Out-Null

    Copy-Item (Join-Path $linDir $BinaryName) (Join-Path $debLib $BinaryName)

    foreach ($dir in $IncludeDirs) {
        $src = Join-Path $linDir $dir
        if (Test-Path $src) {
            Copy-Item -Recurse -Force $src (Join-Path $debLib $dir)
        }
    }

    $control = @(
        "Package: elefante-na-lua",
        "Version: $Version",
        "Architecture: amd64",
        "Maintainer: Gabo",
        "Description: O Elefante na Lua - Jogo educativo RPG sobre PostgreSQL",
        " Um jogo de RPG de turnos educativo que ensina administracao",
        " de PostgreSQL atraves de combate verbal.",
        "Recommends: firefox | chromium | google-chrome-stable"
    )
    $control -join "`n" | Set-Content -Path (Join-Path $debCtrl "control") -Encoding UTF8 -NoNewline

    $postinst = @(
        "#!/bin/bash",
        "ln -sf /usr/lib/elefante-na-lua/$BinaryName /usr/bin/elefante-na-lua",
        "chmod +x /usr/lib/elefante-na-lua/$BinaryName"
    )
    $postinst -join "`n" | Set-Content -Path (Join-Path $debCtrl "postinst") -Encoding UTF8 -NoNewline

    $desktop = @(
        "[Desktop Entry]",
        "Name=O Elefante na Lua",
        "Comment=Jogo educativo RPG sobre PostgreSQL",
        "Exec=/usr/bin/elefante-na-lua",
        "Type=Application",
        "Categories=Education;Game;",
        "Terminal=false"
    )
    $desktop -join "`n" | Set-Content -Path (Join-Path $debApp "elefante-na-lua.desktop") -Encoding UTF8 -NoNewline

    Write-Ok "Estrutura .deb montada em: $debRoot"
    Write-Warn "Para gerar o .deb, execute em Linux/WSL:"
    Write-Host "   dpkg-deb --build dist/deb dist/release/elefante-na-lua_${Version}_amd64.deb" -ForegroundColor White
}

function Package-Rpm {
    Build-Linux | Out-Null
    Write-Step "Preparando estrutura RPM..."

    $rpmDir = Join-Path $DistDir "rpm"
    $specDir = Join-Path $rpmDir "SPECS"
    $srcDir = Join-Path $rpmDir "SOURCES"

    New-Item -ItemType Directory -Path $specDir -Force | Out-Null
    New-Item -ItemType Directory -Path $srcDir  -Force | Out-Null

    Copy-Item (Join-Path "packaging" "elefante.spec") (Join-Path $specDir "elefante.spec")
    $linuxBuildDir = Join-Path $DistDir "linux"
    Copy-Item -Recurse (Join-Path $linuxBuildDir "*") $srcDir

    Write-Ok "Estrutura RPM montada em: $rpmDir"
    Write-Warn "Para gerar o .rpm, execute em Linux/WSL:"
    Write-Host "   rpmbuild -bb dist/rpm/SPECS/elefante.spec" -ForegroundColor White
}

function Verify-NoDevFiles {
    Write-Step "Verificando ausencia de arquivos de desenvolvimento..."
    $leaked = @()
    foreach ($f in $ExcludeFiles) {
        $found = Get-ChildItem -Recurse -Path $DistDir -Filter $f -ErrorAction SilentlyContinue
        if ($found) { $leaked += $found.FullName }
    }
    foreach ($d in $ExcludeDirs) {
        $found = Get-ChildItem -Recurse -Path $DistDir -Directory -Filter $d -ErrorAction SilentlyContinue
        if ($found) { $leaked += $found.FullName }
    }
    if ($leaked.Count -gt 0) {
        Write-Host "[FAIL] Arquivos de desenvolvimento encontrados:" -ForegroundColor Red
        $leaked | ForEach-Object { Write-Host "   $_" -ForegroundColor Red }
        throw "Build falhou: arquivos de desenvolvimento vazaram para dist/"
    }
    Write-Ok "Nenhum arquivo de desenvolvimento encontrado nos pacotes."
}

# ============================================================
# MAIN
# ============================================================
Write-Host ""
Write-Host "O Elefante na Lua - Build System v$Version" -ForegroundColor Magenta
Write-Host ("=" * 50)

Clean

switch ($Target.ToLower()) {
    "windows" { Package-Windows }
    "linux" { Build-Linux | Out-Null }
    "deb" { Package-Deb }
    "rpm" { Package-Rpm }
    "all" { Package-Windows; Package-Deb; Package-Rpm }
    default {
        Write-Host "Uso: .\build.ps1 [-Target windows|linux|deb|rpm|all]"
        exit 1
    }
}

Verify-NoDevFiles

Write-Host ""
Write-Host "Build concluido com sucesso!" -ForegroundColor Green
Write-Host "   Pacotes em: $ReleaseDir\" -ForegroundColor White
Write-Host ""
