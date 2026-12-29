$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

$rtlSources = @(
    'rtl/register_file/register_file.sv',
    'rtl/core/imm_gen.sv',
    'rtl/control/control_unit.sv',
    'rtl/pipeline/if_id_register.sv',
    'rtl/pipeline/instruction_decode.sv'
)

$testSources = @(
    'tb/unit/tb_register_file.sv',
    'tb/unit/tb_if_id_register.sv',
    'tb/unit/tb_instruction_decode.sv'
)

$testTops = @(
    'tb_register_file',
    'tb_if_id_register',
    'tb_instruction_decode'
)

Push-Location $projectRoot
try {
    & vlog -sv @rtlSources @testSources
    if ($LASTEXITCODE -ne 0) {
        throw "Questa vlog failed with exit code $LASTEXITCODE."
    }

    foreach ($top in $testTops) {
        Write-Host "Running $top"
        $output = & vsim -c "work.$top" -do 'run -all; quit -f' 2>&1
        $exitCode = $LASTEXITCODE
        $output | ForEach-Object { Write-Host $_ }

        if ($exitCode -ne 0 -or
            ($output -join "`n") -notmatch 'ALL TESTS PASSED' -or
            ($output -join "`n") -match 'SOME TESTS FAILED|\[FAIL\]|FAIL:') {
            throw "Regression test $top failed (vsim exit code $exitCode)."
        }
    }

    Write-Host 'Phase 1 regression passed.'
}
finally {
    Pop-Location
}
