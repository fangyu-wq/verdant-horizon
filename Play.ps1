# Verdant Horizon | Windows source build for play, --beta79 for comparison.
$ErrorActionPreference = 'Stop'
$runner = Join-Path $PSScriptRoot 'tools\horizon.py'
Push-Location -LiteralPath $PSScriptRoot
try {
    & python -B $runner @args
    if ($LASTEXITCODE -ne 0) { throw "Verdant Horizon exited with code $LASTEXITCODE" }
} finally {
    Pop-Location
}
