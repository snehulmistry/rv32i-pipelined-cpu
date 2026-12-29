param(
    [switch]$Wave
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'work/icarus/architecture'
$executable = Join-Path $outputDirectory 'tb_rv32i_architecture.vvp'
$wavePath = Join-Path $outputDirectory 'rv32i_architecture.vcd'

$sources = @(
    'rtl/alu/alu.sv'
    'rtl/control/branch_unit.sv'
    'rtl/control/control_unit.sv'
    'rtl/core/imm_gen.sv'
    'rtl/core/instruction_memory.sv'
    'rtl/core/program_counter.sv'
    'rtl/core/rv32i_cpu.sv'
    'rtl/memory/data_memory.sv'
    'rtl/register_file/register_file.sv'
    'rtl/pipeline/alu_operand_select.sv'
    'rtl/pipeline/branch_execution.sv'
    'rtl/pipeline/ex_mem_register.sv'
    'rtl/pipeline/execute_stage.sv'
    'rtl/pipeline/execute_stage_forwarded.sv'
    'rtl/pipeline/forwarding_mux.sv'
    'rtl/pipeline/forwarding_unit.sv'
    'rtl/pipeline/hazard_detection_unit.sv'
    'rtl/pipeline/id_ex_register.sv'
    'rtl/pipeline/if_id_register.sv'
    'rtl/pipeline/instruction_decode.sv'
    'rtl/pipeline/instruction_fetch.sv'
    'rtl/pipeline/mem_wb_register.sv'
    'rtl/pipeline/memory_stage.sv'
    'rtl/pipeline/pipeline_control.sv'
    'rtl/pipeline/writeback_stage.sv'
    'tb/tb_rv32i_architecture.sv'
)

Push-Location $projectRoot
try {
    if (-not (Get-Command iverilog -ErrorAction SilentlyContinue)) {
        throw 'iverilog is not available on PATH.'
    }
    if (-not (Get-Command vvp -ErrorAction SilentlyContinue)) {
        throw 'vvp is not available on PATH.'
    }

    New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
    Write-Host 'Compiling architectural test with iverilog -g2012'
    $compileOutput = & iverilog -g2012 -s tb_rv32i_architecture -o $executable @sources 2>&1
    $compileExitCode = $LASTEXITCODE
    $compileOutput | ForEach-Object { Write-Host $_ }
    if ($compileExitCode -ne 0) {
        throw "Architecture test compile failed (exit code $compileExitCode)."
    }

    $vvpArgs = @($executable)
    if ($Wave) {
        $vvpArgs += "+vcd=$wavePath"
    }
    $simulationOutput = & vvp @vvpArgs 2>&1
    $simulationExitCode = $LASTEXITCODE
    $simulationOutput | ForEach-Object { Write-Host $_ }
    $text = $simulationOutput -join "`n"
    if ($simulationExitCode -ne 0 -or
        $text -notmatch '(?im)^RESULT:\s*\d+\s+passed,\s*0\s+failed' -or
        $text -notmatch 'ALL TESTS PASSED') {
        throw "Architecture test failed (vvp exit code $simulationExitCode)."
    }
    if ($Wave) {
        Write-Host "VCD waveform: $wavePath"
    }
}
finally {
    Pop-Location
}
