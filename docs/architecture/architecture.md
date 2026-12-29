# Pipeline Architecture

## Datapath

```mermaid
flowchart LR
  PC[PC / redirect mux] --> IM[Instruction memory]
  IM --> IFID[IF/ID]
  IFID --> DEC[Decode + register file + immediate]
  DEC --> IDEX[ID/EX]
  IDEX --> FWD[Forwarding muxes]
  FWD --> EX[ALU + branch compare / target]
  EX --> EXMEM[EX/MEM]
  EXMEM --> DM[Data memory]
  DM --> MEMWB[MEM/WB]
  MEMWB --> WB[Writeback result mux]
  WB --> RF[Register file]
  RF --> DEC
  EXMEM -. final non-load result .-> FWD
  MEMWB -. final writeback result .-> FWD
  EX -. redirect target .-> PC
```

The pipeline advances one instruction per stage per cycle when unstalled. A redirect selected in EX changes the next fetch PC and invalidates younger instructions. `rv32i_cpu` contains the integration wiring; individual stage and pipeline-register modules remain separately testable.

## Stage responsibilities and pipeline registers

| Boundary | Main carried information |
| --- | --- |
| IF/ID | Fetched instruction, its PC, and PC+4 |
| ID/EX | Source register numbers and values, destination, immediate, PC/PC+4, ALU and memory controls, branch/jump controls, and result selector |
| EX/MEM | ALU/address result, forwarded store data, PC+4, U-immediate, destination, memory controls, register-write control, and result selector |
| MEM/WB | ALU result, memory read value, PC+4, U-immediate, destination, register-write control, and result selector |

IF selects sequential PC+4 except on reset or redirect. ID generates controls and marks whether each source is actually read by the decoded instruction, preventing immediate fields from being mistaken for rs2 dependencies. These source-use flags feed the decode-stage load-use hazard detector directly; they are not carried in ID/EX. EX computes arithmetic/logical results and evaluates branches with the forwarded operands. JAL targets PC plus the decoded immediate; JALR targets forwarded rs1 plus immediate with bit zero cleared. MEM performs lane placement and extraction. WB selects ALU, loaded data, PC+4, or U-immediate, which supports ordinary ALU operations, loads, jump links, LUI, and AUIPC.

## Forwarding and hazards

The forwarding unit compares nonzero source registers against in-flight destinations. EX/MEM match wins over MEM/WB match. EX/MEM load data is not used before it exists; the matching MEM/WB value supplies it after the load advances. The forwarded value is the selected final result, including PC+4 and U-immediate result types. Branch comparisons and store payloads receive the same source forwarding as ALU inputs. Register x0 is never treated as a dependency and remains zero.

The load-use detector stalls only when the instruction in ID/EX is a load whose nonzero destination matches an ID source marked as used. It holds PC and IF/ID and flushes ID/EX to insert a bubble. This gives the load time to reach the forwarding path.

## Reset, stall, flush, and redirect priority

| Logic | Priority |
| --- | --- |
| PC | Reset to initial value; else redirect target; else hold on stall; else PC+4 |
| IF/ID | Reset/flush to bubble; else hold on stall; else capture fetched instruction |
| ID/EX | Reset/flush to bubble; else hold if requested; else capture decoded controls/data |
| EX/MEM | Reset/flush to bubble; else hold if requested; else capture execute outputs |
| MEM/WB | Reset/flush to bubble; else hold if requested; else capture memory-stage outputs |
| Top-level control | Redirect is given priority over a simultaneous load-use stall. The redirect is taken and younger instructions are flushed. |

This prevents wrong-path register writes and stores because flushed instructions carry inactive side-effect controls. Reset is synchronous in the integrated pipeline register path. Instruction/data arrays are not cleared by reset.

## Memory behavior

Data memory is little-endian, addressed by byte address, and stored as 32-bit words. Byte and halfword accesses select lanes using low address bits and expose byte write enables. LB/LH sign-extend; LBU/LHU zero-extend; LW returns the complete word. SB/SH/SW update only the selected byte lanes. Halfwords at odd addresses and words not aligned to four bytes are reported as misaligned. Any access outside the configured word array is reported out of bounds. Faulting reads return zero; faulting stores do not update memory. Faults are observable at the CPU output and are not converted to architectural traps.

Instruction-address-misalignment exceptions are not implemented. JALR clears target bit 0, but the core does not detect a target with bit 1 set. Branch and JAL targets can also be misaligned; instruction fetch indexes by the word address and does not report this condition.

## Verification scope

The Icarus regression includes unit tests and CPU tests. The architectural test executes every listed instruction variant and checks selected architectural results, hazards, redirects, and memory faults. Verification is directed: there is no independent reference-model comparison or randomized instruction testing, and taken/not-taken coverage is incomplete for some conditional branches. Refer to the final Phase 6 run summary in the root README/project report for the executed result. The RTL is synthesis-oriented SystemVerilog; synthesis has not yet been verified. The design does not claim full RV32I compliance, privileged architecture support, or physical implementation closure.
