<div align="center">

# RV32I Five-Stage Pipelined CPU

![HDL](https://img.shields.io/badge/HDL-SystemVerilog%20%28IEEE%201800--2012%29-blue) ![Verification](https://img.shields.io/badge/Verification-342%2F342%20Checks%20Passed-brightgreen) ![Tools](https://img.shields.io/badge/Tools-Icarus%20%7C%20QuestaSim%202024.1%20%7C%20Graphviz-orange) ![Year](https://img.shields.io/badge/Year-2026-lightgrey)

**A synthesis-oriented SystemVerilog implementation of a classic five-stage pipelined RV32I integer processor core (`rv32i_cpu`).**

[Microarchitecture](#microarchitecture-overview) • [Instruction Set](#implemented-instruction-set-rv32i) • [Getting Started](#getting-started--toolflows) • [Verification](#verification-status) • [Synthesis](#synthesis-preparation-yosys) • [Roadmap](#future-roadmap)

</div>

---

## Overview

`rv32i_cpu` is a compact, synthesis-oriented **RV32I** integer core organized as a classic five-stage pipeline (`IF` → `ID` → `EX` → `MEM` → `WB`). The project emphasizes explicit pipeline control, full data forwarding, load-use hazard interlocks, memory alignment/bounds checking, and a self-checking verification suite.

The RTL was initially developed and verified using **Icarus Verilog** and subsequently compiled cleanly in **Siemens QuestaSim 2024.1** to ensure strict IEEE 1800-2012 SystemVerilog compatibility across both open-source and commercial EDA toolflows. **Graphviz** was used to render `.dot` graphs into architecture and datapath visualizations.

### Key Highlights

* **Classic 5-Stage Pipeline:** Explicit pipeline register structures (`IF/ID`, `ID/EX`, `EX/MEM`, `MEM/WB`) with deterministic control flow.
* **Hazard & Control Handling:** `EX/MEM` and `MEM/WB` operand forwarding (including branch operands and store data), load-use stall interlocks, and same-cycle `WB`-to-`ID` register file write-through.
* **Memory Protection & Observability:** Byte/halfword/word lane enables, alignment/bounds checks (zero-return on faulty loads, write suppression on faulty stores), and top-level debug visibility for `current_pc`, memory faults, illegal instructions, stalls, and redirects.
* **Dual-Simulator Compatibility:** Developed and simulated in **Icarus Verilog (`-g2012`)** and compiled cleanly in **QuestaSim 2024.1**.
* **Self-Checking Verification:** 26 unit, integration, and architectural testbenches executing **342 directed checks** with **0 failures**.
* **Hardware Visualization:** `.dot` architectural and datapath graphs rendered via **Graphviz**.

---

## Microarchitecture Overview

<p align="center"> <img src="docs/architecture/rv32i_datapath.png" alt="RV32I CPU 5-Stage Pipelined Datapath" width="100%"> </p>

The top-level core in [`rtl/core/rv32i_cpu.sv`](rtl/core/rv32i_cpu.sv) integrates all five stages and exposes `current_pc`, memory fault flags, illegal-instruction status, load-use stall, and redirect indications for external monitoring and verification.

### Pipeline Stages

| Stage | Responsibilities |
| :--- | :--- |
| **IF** | PC selection, `PC + 4` calculation, and instruction-memory fetch |
| **ID** | Instruction decode, register file reads, immediate generation, source-use classification, and control generation |
| **EX** | ALU execution, operand forwarding, branch comparison, and branch/`JAL`/`JALR` target resolution |
| **MEM** | Byte/halfword/word loads and stores, byte-lane enables, and alignment/bounds checking |
| **WB** | Result selection (`ALU`, `MEM`, `PC + 4`, or `U-immediate`) and register file writeback |

### Forwarding & Hazard Resolution

* **Forwarding Priority:** `EX/MEM` forwarding takes priority over `MEM/WB` forwarding when both stages match a source register. Forwarded values feed ALU operands, branch comparisons, and store data.
* **Load-Use Interlock:** A load-use dependency stalls `PC` and `IF/ID` while injecting a bubble into `ID/EX`; the loaded value is forwarded once available from the `MEM` stage.
* **Register File:** `x0` is hardwired to zero with internal write-through logic to resolve same-cycle `WB`/`ID` dependencies.

### Control Priority

1. **Reset** *(highest priority)* — Initializes pipeline state and control registers.
2. **Redirect** *(overrides stall)* — Updates `PC` to the branch/jump target and flushes younger instructions in `IF/ID` and `ID/EX`.
3. **Load-Use Stall** — Holds `PC` and `IF/ID` while flushing `ID/EX`.
4. **Normal Operation** — Pipeline registers capture on the active clock edge.

> \[!TIP\] For detailed signal flow, hazard equations, and control priority diagrams, see [`docs/architecture/architecture.md`](docs/architecture/architecture.md).

---

## Implemented Instruction Set (RV32I)

The core implements **37 base RV32I integer instructions**:

| Instruction Group | Supported Mnemonics |
| :--- | :--- |
| **Register Arithmetic / Logical** | `ADD`, `SUB`, `AND`, `OR`, `XOR` |
| **Register Shifts** | `SLL`, `SRL`, `SRA` |
| **Register Comparisons** | `SLT`, `SLTU` |
| **Immediate Arithmetic / Logical** | `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI` |
| **Immediate Shifts** | `SLLI`, `SRLI`, `SRAI` |
| **Loads** | `LB`, `LH`, `LW`, `LBU`, `LHU` |
| **Stores** | `SB`, `SH`, `SW` |
| **Conditional Branches** | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` |
| **Upper Immediates** | `LUI`, `AUIPC` |
| **Jumps** | `JAL`, `JALR` |

<details> <summary><strong>Design Scope & Known Limitations</strong></summary>

This is a focused portfolio RTL core and does not claim full RISC-V unprivileged/privileged ISA compliance:

* **Unimplemented ISA Features:** `FENCE`, `ECALL`, `EBREAK`, CSR instructions, privileged modes, interrupts, and architectural trap/exception handlers.
* **Fault Handling:** Illegal instructions and misaligned/out-of-bounds data accesses are flagged at the top level rather than triggering architectural trap entry or halt. Faulty data loads return `0`; faulty stores are suppressed.
* **Instruction Alignment:** `JALR` clears target bit 0 per RV32I, but bit-1 instruction-address misalignment is not checked for branches, `JAL`, or `JALR`.
* **Memory Model:** Instruction memory is a parameterized internal array initialized by the testbench (no external bus or program-loading interface). Data memory is a parameterized word array and is not cleared on reset.

</details>

---

## Repository Structure

```text
rv32i-pipelined-cpu/
├── rtl/                 # Core top-level (rv32i_cpu.sv) and pipeline stage modules
├── tb/
│   ├── unit/            # Self-checking module-level unit testbenches
│   └── ...              # Integration and end-to-end architectural tests
├── scripts/             # Icarus regression, cleanup, and Yosys synthesis scripts
├── docs/
│   └── architecture/    # Pipeline architecture, control docs, and rv32i_datapath.jpg
└── work/                # Generated simulation/build artifacts (git-ignored)
```

---

## Getting Started & Toolflows

Clone the repository:

```bash
git clone https://github.com/snehulmistry/rv32i-pipelined-cpu.git
cd rv32i-pipelined-cpu
```

### 1. Icarus Verilog (Primary Open-Source Flow)

Ensure `iverilog` and `vvp` are available on your `PATH`. From the repository root:

```powershell
# Run the full regression suite (compiles each TB with -g2012, runs vvp, elaborates top)
.\scripts\run_regression_icarus.ps1

# Run the end-to-end architectural test
.\scripts\run_architecture_icarus.ps1

# Run architectural test and dump VCD (work/icarus/architecture/rv32i_architecture.vcd)
.\scripts\run_architecture_icarus.ps1 -Wave

# Clean generated simulation artifacts
.\scripts\clean_simulation.ps1
```

### 2. Siemens QuestaSim 2024.1

After initial development and regression testing in Icarus Verilog, the SystemVerilog RTL was compiled in **QuestaSim 2024.1** to validate strict IEEE 1800-2012 compliance under a commercial simulator.

```tcl
vlib work
vlog -sv rtl/.../*.sv
```

> \[!NOTE\] Pass package/header files first if compiling manually outside the automated scripts.

### 3. Graphviz Visualization

Architecture and datapath `.dot` files can be rendered to `.png` or `.jpg` using Graphviz:

```bash
dot -Tpng diagram.dot -o diagram.png
```

---

## Verification Status

| Metric | Result |
| :--- | :--- |
| **Testbenches** | 26 (Unit + Integration + Architectural) |
| **Total Self-Checks** | 342 |
| **Passed / Failed** | **342 Passed / 0 Failed** |
| **Verification Style** | Directed, self-checking SystemVerilog testbenches |

> \[!NOTE\] The regression reports per-test pass/fail counts and exits non-zero on any compile, runtime, or self-check failure. It exercises every implemented instruction variant, but does not yet include a golden reference model (e.g., Spike/ISS co-simulation), constrained-random instruction generation, or exhaustive taken/not-taken coverage across all conditional branch permutations.

---

## Synthesis Preparation (Yosys)

A Yosys preparation script is included at `scripts/synth_rv32i_cpu.ys` to support hierarchy checks, process lowering, latch detection, memory collection/mapping, cell statistics, and JSON netlist export:

```powershell
.\scripts\run_yosys_synth.ps1
```

> \[!IMPORTANT\] The RTL is written in a synthesis-oriented style, but synthesis has **not yet been verified** on a Yosys-enabled environment. No cell counts, timing closure, area, or power metrics are claimed. Inferred memory behavior and synthesis warnings should be reviewed once run through Yosys or a vendor synthesis tool.

---

## Future Roadmap

* \[ \] **Synthesis & Timing Closure:** Verify full Yosys synthesis flow, review inferred memory mapping, and target an FPGA board.
* \[ \] **Expanded Verification:** Add golden reference model co-simulation (Spike/ISS) and constrained-random instruction streams.
* \[ \] **Run DOOM:** Add memory-mapped framebuffer/peripheral support and port DOOM to the core.
* \[ \] **Boot Arch Linux + Hyprland:** Expand the core with CSRs, privileged modes, interrupts, MMU (Sv32), and SoC peripherals to eventually boot Arch Linux with a Hyprland shell.
