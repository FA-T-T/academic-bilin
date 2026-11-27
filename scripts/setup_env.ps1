# First-time environment check & auto-installer for academic-bilin (Windows PowerShell)
# Ensures: typst (>=0.14), python (>=3.11 with tomllib), and pdftocairo (Poppler).
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts/setup_env.ps1
#   powershell -ExecutionPolicy Bypass -File scripts/setup_env.ps1 -CheckOnly

param(
    [switch]$CheckOnly
)

$ErrorActionPreference = "Stop"

function Refresh-Path {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

function Find-Python {
    foreach ($cand in @("python", "python3", "py")) {
        $cmd = Get-Command $cand -ErrorAction SilentlyContinue
        if ($cmd) {
            try {
                if ($cand -eq "py") {
                    & py -3 -c "import sys, tomllib; assert sys.version_info >= (3, 11)" 2>$null
                    if ($LASTEXITCODE -eq 0) { return "py -3" }
                } else {
                    & $cmd.Source -c "import sys, tomllib; assert sys.version_info >= (3, 11)" 2>$null
                    if ($LASTEXITCODE -eq 0) { return $cmd.Source }
                }
            } catch {}
        }
    }
    return $null
}

function Find-Cmd($name) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

$typstBin = Find-Cmd "typst"
$pythonBin = Find-Python
$pdftocairoBin = Find-Cmd "pdftocairo"

$missing = @()
if (-not $typstBin) { $missing += "typst" }
if (-not $pythonBin) { $missing += "python>=3.11" }
if (-not $pdftocairoBin) { $missing += "poppler" }

if ($missing.Count -eq 0) {
    Write-Host "OK: environment ready"
    Write-Host "  TYPST_BIN=$typstBin ($(& $typstBin --version))"
    Write-Host "  PYTHON_BIN=$pythonBin"
    Write-Host "  PDFTOCAIRO_BIN=$pdftocairoBin"
    exit 0
}

Write-Host "Missing dependencies: $($missing -join ', ')"
if ($CheckOnly) { exit 1 }

$hasWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
$hasChoco  = [bool](Get-Command choco  -ErrorAction SilentlyContinue)
$hasScoop  = [bool](Get-Command scoop  -ErrorAction SilentlyContinue)

if (-not $typstBin) {
    if ($hasWinget) { winget install --id Typst.Typst -e --accept-source-agreements --accept-package-agreements }
    elseif ($hasScoop) { scoop install typst }
    elseif ($hasChoco) { choco install typst -y }
    else { Write-Error "No package manager (winget/scoop/choco) found. Install Typst from https://github.com/typst/typst/releases"; exit 1 }
}

if (-not $pythonBin) {
    if ($hasWinget) { winget install --id Python.Python.3.12 -e --accept-source-agreements --accept-package-agreements }
    elseif ($hasScoop) { scoop install python }
    elseif ($hasChoco) { choco install python -y }
    else { Write-Error "No package manager found. Install Python 3.11+ from https://www.python.org/downloads/"; exit 1 }
}

if (-not $pdftocairoBin) {
    if ($hasWinget) { winget install --id oschwartz10612.Poppler -e --accept-source-agreements --accept-package-agreements }
    elseif ($hasScoop) { scoop install poppler }
    elseif ($hasChoco) { choco install poppler -y }
    else { Write-Error "No package manager found. Install Poppler from https://github.com/oschwartz10612/poppler-windows/releases"; exit 1 }
}

Refresh-Path
$typstBin = Find-Cmd "typst"
$pythonBin = Find-Python
$pdftocairoBin = Find-Cmd "pdftocairo"

if (-not $typstBin -or -not $pythonBin -or -not $pdftocairoBin) {
    Write-Error "Installation incomplete. Reopen your shell if PATH was just updated. Detected: typst=$typstBin python=$pythonBin pdftocairo=$pdftocairoBin"
    exit 1
}

Write-Host "OK: environment installed and verified"
Write-Host "  TYPST_BIN=$typstBin ($(& $typstBin --version))"
Write-Host "  PYTHON_BIN=$pythonBin"
Write-Host "  PDFTOCAIRO_BIN=$pdftocairoBin"
