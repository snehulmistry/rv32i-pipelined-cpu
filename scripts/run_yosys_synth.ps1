$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
try {
    $yosys = Get-Command yosys -ErrorAction SilentlyContinue
    if (-not $yosys) {
        Write-Error 'Yosys is not available on PATH. Synthesis was not run.'
        exit 127
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $projectRoot 'work/yosys') | Out-Null
    & $yosys.Source -s (Join-Path $PSScriptRoot 'synth_rv32i_cpu.ys')
    if ($LASTEXITCODE -ne 0) { throw "Yosys failed with exit code $LASTEXITCODE." }
}
finally { Pop-Location }
