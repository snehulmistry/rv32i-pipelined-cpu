# RV32I Five-Stage Pipelined CPU

Synthesis-oriented SystemVerilog RTL for a compact RV32I integer core, organized as a classic five-stage pipeline. Synthesis has not yet been verified. The project emphasizes explicit pipeline control, forwarding, load-use interlocks, memory access checks, and self-checking simulation. This is a portfolio RTL project; it does not claim complete privileged or unprivileged ISA compliance.

## Architecture

The CPU in [`rtl/core/rv32i_cpu.sv`](rtl/core/rv32i_cpu.sv) connects instruction fetch, decode, execute, memory, and writeback. `current_pc`, memory fault details, illegal-instruction indication, load-use stall, and redirect status are observable at the top level.

| Stage | Responsibilities |
| --- | --- |
| IF | PC selection, PC+4, and instruction-memory fetch |
| ID | Instruction decode, register reads, immediate generation, source-use classification, and control generation |
| EX | ALU operations, operand forwarding, branch comparison, and branch/JAL/JALR target selection |
| MEM | Byte/halfword/word loads and stores, lane enables, access alignment/bounds checks |
| WB | Select ALU, memory, PC+4, or U-immediate result and write the register file |

Pipeline register payloads are held in IF/ID, ID/EX, EX/MEM, and MEM/WB structures. A load-use dependency holds PC and IF/ID and injects a bubble into ID/EX. EX/MEM forwarding has priority over MEM/WB forwarding when both match; branch operands and store data use the forwarded values. A load is forwarded after its memory result is available. The register file keeps x0 at zero and provides write-through behavior for same-cycle WB/ID dependencies.

Control priority is reset first. A redirect beats a stall: the PC takes the target and younger IF/ID and ID/EX instructions are flushed. Without a redirect, a load-use stall holds PC and IF/ID while flushing ID/EX. Pipeline registers otherwise capture on the active clock edge. See [`docs/architecture/architecture.md`](docs/architecture/architecture.md) for signal-flow and priority details.

## Implemented instruction groups

| Group | Instructions |
| --- | --- |
| Register arithmetic/logical | ADD, SUB, AND, OR, XOR |
| Register shifts | SLL, SRL, SRA |
| Register comparisons | SLT, SLTU |
| Immediate arithmetic/logical | ADDI, SLTI, SLTIU, XORI, ORI, ANDI |
| Immediate shifts | SLLI, SRLI, SRAI |
| Loads | LB, LH, LW, LBU, LHU |
| Stores | SB, SH, SW |
| Conditional branches | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Upper immediates | LUI, AUIPC |
| Jumps | JAL, JALR |

Instruction support is limited to the listed operations and encodings. FENCE, ECALL, EBREAK, CSR instructions, privileged modes, interrupts, and exceptions are not implemented. Instruction-address-misalignment exceptions are not implemented: JALR clears target bit 0, but bit-1 misalignment is not detected; branch and JAL targets can also be misaligned. The design exposes illegal instruction and data-memory fault indications but does not implement architectural trap entry or halt behavior. Misaligned or out-of-bounds data access is reported; reads return zero and stores are suppressed. Instruction memory is a parameterized internal array and requires initialization by a simulation testbench; there is no external bus or program-loading port. Data memory is a parameterized word array and is not reset.

## Repository layout

```text
rtl/                 CPU and stage/module RTL
tb/unit/             Self-checking unit tests
tb/                  Integration and architectural tests
scripts/             Icarus, cleanup, and Yosys preparation scripts
docs/architecture/   Pipeline architecture and control documentation
work/                Generated simulation output (ignored by Git)
```

## Requirements and simulation

Install Icarus Verilog with `iverilog` and `vvp` available on PATH. From the repository root, run:

```powershell
.\scripts\run_regression_icarus.ps1
```

The regression compiles each self-checking testbench independently using `iverilog -g2012`, runs it with `vvp`, then elaborates all RTL files together with `rv32i_cpu` as the top. Binaries and output are written under `work/icarus/regression`.

Run just the end-to-end architectural test:

```powershell
.\scripts\run_architecture_icarus.ps1
```

Add `-Wave` to emit a VCD at `work/icarus/architecture/rv32i_architecture.vcd`:

```powershell
.\scripts\run_architecture_icarus.ps1 -Wave
```

Remove generated simulation output with:

```powershell
.\scripts\clean_simulation.ps1
```

The regression reports per-test pass/fail counts and exits unsuccessfully if compilation, simulation, or a self-check fails. The previously completed Phase 5 run reported **26 testbenches, 342 checks passed, 0 failed**. Phase 6 rerun results are reported separately and should be used to confirm this snapshot.

Verification is directed and self-checking. There is no independent reference-model comparison or randomized instruction testing, and taken/not-taken coverage is incomplete for some conditional branches. The tests demonstrate execution of every listed instruction variant, but do not establish exhaustive behavior across all operand values and pipeline interactions.

## Synthesis preparation

`scripts/synth_rv32i_cpu.ys` prepares hierarchy checks, process lowering, latch checks, memory collection, memory mapping, cell statistics, and JSON output. Run it through:

```powershell
.\scripts\run_yosys_synth.ps1
```

The implementation is synthesis-oriented SystemVerilog RTL; synthesis has not yet been verified. Yosys was not present on PATH during this project pass, so no synthesis or cell statistics are claimed. This flow is preparation only; it does not provide FPGA/ASIC technology mapping, timing analysis, physical area, or power estimates. Inferred memory mapping and warnings need review on a Yosys-enabled environment.
