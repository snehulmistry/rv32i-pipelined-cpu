$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'run_regression_icarus.ps1')
exit $LASTEXITCODE
