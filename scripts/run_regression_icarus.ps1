$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'work/icarus/regression'

# Every bench is compiled independently with its explicit RTL dependencies.
$tests = @(
    @{ Top = 'tb_alu'; Sources = @('rtl/alu/alu.sv', 'tb/unit/tb_alu.sv') },
    @{ Top = 'tb_alu_operand_select'; Sources = @('rtl/pipeline/alu_operand_select.sv', 'tb/unit/tb_alu_operand_select.sv') },
    @{ Top = 'tb_branch_unit'; Sources = @('rtl/control/branch_unit.sv', 'tb/unit/tb_branch_unit.sv') },
    @{ Top = 'tb_branch_execution'; Sources = @('rtl/control/branch_unit.sv', 'rtl/pipeline/forwarding_mux.sv', 'rtl/pipeline/branch_execution.sv', 'tb/unit/tb_branch_execution.sv') },
    @{ Top = 'tb_control_unit'; Sources = @('rtl/control/control_unit.sv', 'tb/unit/tb_control_unit.sv') },
    @{ Top = 'tb_data_memory'; Sources = @('rtl/memory/data_memory.sv', 'tb/unit/tb_data_memory.sv') },
    @{ Top = 'tb_ex_mem_register'; Sources = @('rtl/pipeline/ex_mem_register.sv', 'tb/unit/tb_ex_mem_register.sv') },
    @{ Top = 'tb_execute_stage'; Sources = @('rtl/alu/alu.sv', 'rtl/pipeline/alu_operand_select.sv', 'rtl/pipeline/execute_stage.sv', 'tb/unit/tb_execute_stage.sv') },
    @{ Top = 'tb_execute_stage_forwarded'; Sources = @('rtl/alu/alu.sv', 'rtl/pipeline/alu_operand_select.sv', 'rtl/pipeline/execute_stage.sv', 'rtl/pipeline/forwarding_mux.sv', 'rtl/pipeline/execute_stage_forwarded.sv', 'tb/unit/tb_execute_stage_forwarded.sv') },
    @{ Top = 'tb_forwarding_mux'; Sources = @('rtl/pipeline/forwarding_mux.sv', 'tb/unit/tb_forwarding_mux.sv') },
    @{ Top = 'tb_forwarding_unit'; Sources = @('rtl/pipeline/forwarding_unit.sv', 'tb/unit/tb_forwarding_unit.sv') },
    @{ Top = 'tb_hazard_detection_unit'; Sources = @('rtl/pipeline/hazard_detection_unit.sv', 'tb/unit/tb_hazard_detection_unit.sv') },
    @{ Top = 'tb_id_ex_register'; Sources = @('rtl/pipeline/id_ex_register.sv', 'tb/unit/tb_id_ex_register.sv') },
    @{ Top = 'tb_if_id_register'; Sources = @('rtl/pipeline/if_id_register.sv', 'tb/unit/tb_if_id_register.sv') },
    @{ Top = 'tb_imm_gen'; Sources = @('rtl/core/imm_gen.sv', 'tb/unit/tb_imm_gen.sv') },
    @{ Top = 'tb_instruction_decode'; Sources = @('rtl/register_file/register_file.sv', 'rtl/core/imm_gen.sv', 'rtl/control/control_unit.sv', 'rtl/pipeline/instruction_decode.sv', 'tb/unit/tb_instruction_decode.sv') },
    @{ Top = 'tb_instruction_fetch'; Sources = @('rtl/core/program_counter.sv', 'rtl/core/instruction_memory.sv', 'rtl/pipeline/instruction_fetch.sv', 'tb/unit/tb_instruction_fetch.sv') },
    @{ Top = 'tb_instruction_memory'; Sources = @('rtl/core/instruction_memory.sv', 'tb/tb_instruction_memory.sv') },
    @{ Top = 'tb_mem_wb_register'; Sources = @('rtl/pipeline/mem_wb_register.sv', 'tb/unit/tb_mem_wb_register.sv') },
    @{ Top = 'tb_memory_stage'; Sources = @('rtl/memory/data_memory.sv', 'rtl/pipeline/mem_wb_register.sv', 'rtl/pipeline/writeback_stage.sv', 'rtl/pipeline/memory_stage.sv', 'tb/unit/tb_memory_stage.sv') },
    @{ Top = 'tb_pipeline_control'; Sources = @('rtl/core/program_counter.sv', 'rtl/pipeline/if_id_register.sv', 'rtl/pipeline/id_ex_register.sv', 'rtl/pipeline/pipeline_control.sv', 'tb/unit/tb_pipeline_control.sv') },
    @{ Top = 'tb_program_counter'; Sources = @('rtl/core/program_counter.sv', 'tb/unit/tb_program_counter.sv') },
    @{ Top = 'tb_register_file'; Sources = @('rtl/register_file/register_file.sv', 'tb/unit/tb_register_file.sv') },
    @{ Top = 'tb_writeback_stage'; Sources = @('rtl/pipeline/writeback_stage.sv', 'tb/unit/tb_writeback_stage.sv') },
    @{ Top = 'tb_rv32i_cpu'; Sources = @('rtl/alu/alu.sv', 'rtl/control/branch_unit.sv', 'rtl/control/control_unit.sv', 'rtl/core/imm_gen.sv', 'rtl/core/instruction_memory.sv', 'rtl/core/program_counter.sv', 'rtl/core/rv32i_cpu.sv', 'rtl/memory/data_memory.sv', 'rtl/register_file/register_file.sv', 'rtl/pipeline/alu_operand_select.sv', 'rtl/pipeline/branch_execution.sv', 'rtl/pipeline/ex_mem_register.sv', 'rtl/pipeline/execute_stage.sv', 'rtl/pipeline/execute_stage_forwarded.sv', 'rtl/pipeline/forwarding_mux.sv', 'rtl/pipeline/forwarding_unit.sv', 'rtl/pipeline/hazard_detection_unit.sv', 'rtl/pipeline/id_ex_register.sv', 'rtl/pipeline/if_id_register.sv', 'rtl/pipeline/instruction_decode.sv', 'rtl/pipeline/instruction_fetch.sv', 'rtl/pipeline/mem_wb_register.sv', 'rtl/pipeline/memory_stage.sv', 'rtl/pipeline/pipeline_control.sv', 'rtl/pipeline/writeback_stage.sv', 'tb/tb_rv32i_cpu.sv') },
    @{ Top = 'tb_rv32i_architecture'; Sources = @('rtl/alu/alu.sv', 'rtl/control/branch_unit.sv', 'rtl/control/control_unit.sv', 'rtl/core/imm_gen.sv', 'rtl/core/instruction_memory.sv', 'rtl/core/program_counter.sv', 'rtl/core/rv32i_cpu.sv', 'rtl/memory/data_memory.sv', 'rtl/register_file/register_file.sv', 'rtl/pipeline/alu_operand_select.sv', 'rtl/pipeline/branch_execution.sv', 'rtl/pipeline/ex_mem_register.sv', 'rtl/pipeline/execute_stage.sv', 'rtl/pipeline/execute_stage_forwarded.sv', 'rtl/pipeline/forwarding_mux.sv', 'rtl/pipeline/forwarding_unit.sv', 'rtl/pipeline/hazard_detection_unit.sv', 'rtl/pipeline/id_ex_register.sv', 'rtl/pipeline/if_id_register.sv', 'rtl/pipeline/instruction_decode.sv', 'rtl/pipeline/instruction_fetch.sv', 'rtl/pipeline/mem_wb_register.sv', 'rtl/pipeline/memory_stage.sv', 'rtl/pipeline/pipeline_control.sv', 'rtl/pipeline/writeback_stage.sv', 'tb/tb_rv32i_architecture.sv') }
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
    $rtlSources = @(
        Get-ChildItem -Path (Join-Path $projectRoot 'rtl') -Recurse -Filter '*.sv' |
            Sort-Object FullName |
            ForEach-Object { $_.FullName }
    )
    Write-Host "`nElaborating all RTL sources together with rv32i_cpu as top"
    $rtlCompileOutput = & iverilog -g2012 -s rv32i_cpu -tnull @rtlSources 2>&1
    $rtlCompileExitCode = $LASTEXITCODE
    $rtlCompileOutput | ForEach-Object { Write-Host $_ }
    if ($rtlCompileExitCode -ne 0) {
        throw "Combined RTL elaboration failed (iverilog exit code $rtlCompileExitCode)."
    }

    $totalPassed = 0
    $totalFailed = 0
    $failedTests = @()

    foreach ($test in $tests) {
        $executable = Join-Path $outputDirectory ($test.Top + '.vvp')
        Write-Host "`nCompiling $($test.Top) with Icarus Verilog (-g2012)"
        $compileOutput = & iverilog -g2012 -s $test.Top -o $executable @($test.Sources) 2>&1
        $compileExitCode = $LASTEXITCODE
        $compileOutput | ForEach-Object { Write-Host $_ }
        if ($compileExitCode -ne 0) {
            $failedTests += "$($test.Top): compile failed (exit $compileExitCode)"
            Write-Host "Skipping simulation for $($test.Top)."
            continue
        }

        Write-Host "Running $($test.Top)"
        $simulationOutput = & vvp $executable 2>&1
        $simulationExitCode = $LASTEXITCODE
        $simulationOutput | ForEach-Object { Write-Host $_ }
        $text = $simulationOutput -join "`n"

        $passed = 0
        $failed = 0
        if ($text -match '(?im)^Passed:\s*(\d+)\s*$') {
            $passed = [int]$Matches[1]
            if ($text -match '(?im)^Failed:\s*(\d+)\s*$') {
                $failed = [int]$Matches[1]
            }
        }
        elseif ($text -match '(?im)^RESULT:\s*(\d+)\s+passed,\s*(\d+)\s+failed') {
            $passed = [int]$Matches[1]
            $failed = [int]$Matches[2]
        }
        else {
            $failedTests += "$($test.Top): no pass/fail summary found"
            continue
        }

        Write-Host "Count: $passed passed, $failed failed"
        $totalPassed += $passed
        $totalFailed += $failed
        if ($simulationExitCode -ne 0 -or $failed -ne 0 -or
            $text -notmatch 'ALL TESTS PASSED') {
            $failedTests += "$($test.Top): simulation failed (exit $simulationExitCode)"
        }
    }

    Write-Host "`nRegression summary: $totalPassed passed, $totalFailed failed."
    if ($failedTests.Count -gt 0) {
        $failedTests | ForEach-Object { Write-Host "FAILED: $_" }
        throw "Regression had $($failedTests.Count) failing test(s)."
    }
    Write-Host "All $($tests.Count) regression testbenches passed."
}
finally {
    Pop-Location
}
