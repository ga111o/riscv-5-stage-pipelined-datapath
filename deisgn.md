# Assignment 7 — 5-Stage Pipelined Datapath: What Must Be Done

## Context

This assignment (`assignemnt.md`) upgrades the previous single-cycle RISC-V datapath
(`previous_assignment_codebase/`) into a **5-stage pipeline (IF/ID/EX/MEM/WB)** with a
**forwarding unit** and a **hazard detection unit**. The instructor provides 3 finished
modules, 6 reusable modules, and **7 skeletons (header only)** that we must implement,
plus 2 helper muxes and a testbench. Final verification runs `sort.bin` (correctness vs.
single-cycle) and `hazard_test.bin` (hazard handling). ISA to support:
`add, addi, lw, sw, beq, blt, bge`.

All work happens in `5-stage-pipelined-datapath/Code/`.
`iverilog`, `vvp`, `gtkwave` are installed.

## Current state of `Code/`

- **Provided complete (do not modify):** `pc_register.v`, `next_pc_logic.v`, `rf.v`.
  **These match assignment Table 2 and are already pipeline-ready.** (The previous
  assignment's same-named files are DIFFERENT and must NOT be reused — assignment §1 warns
  that their internal logic was modified for this assignment.)
  - `pc_register.v`: ports `clk, reset_n, PCWrite, next_PC → PC`. **It HAS a `PCWrite`
    port:** when `PCWrite=0` the PC holds its value (load-use stall), so no external PC-hold
    mux is needed — the hazard unit's `PCWrite` drives this port directly. See Task 6.
  - `next_pc_logic.v`: ports `if_PC, ex_PC, imm, Branch, funct3, Z, alu_out →
    next_PC, BranchTaken`. It forms the sequential PC from **`if_PC` (`if_PC+4`)** and the
    branch target from **`ex_PC` (`ex_PC + (imm<<1)`)** — i.e. branches resolve in EX while
    fetch advances from IF — selects per `funct3` (beq uses `Z`, blt/bge use `alu_out[0]`),
    and **outputs `BranchTaken` directly**. We do NOT synthesize `BranchTaken` ourselves: we
    feed the module the EX-stage PC/flags and take its `BranchTaken` straight to the hazard
    unit. See Tasks 5 & 6.
  - `rf.v`: write is on **`negedge clk`** (non-blocking), async read, x0 hardwired to 0.
    Because the write lands on the falling edge (mid-cycle), a value written back in WB is
    visible to the **same-cycle ID read** (second half) and is latched correctly into ID/EX at
    the next posedge — so the classic 3-apart WB→ID RAW is resolved by `rf` itself, with no
    extra bypass mux. See Task 6.
- **Skeletons to implement (header only, `// TODO`):** `reg_if_id.v`, `reg_id_ex.v`,
  `reg_ex_mem.v`, `reg_mem_wb.v`, `hazard_detection_unit.v`, `forwarding_unit.v`,
  `pipeline_datapath.v`.
- **Missing entirely (must add):** `instruction_memory.v`, `control_unit.v`, `immgen_unit.v`,
  `alu_control_unit.v`, `alu.v`, `data_memory.v` (copy from previous), `mux32.v`, `mux32_3.v`
  (new), and `tb_pipeline_datapath.v` (new — none exists in `Code/`).
- Test data present: `sort.bin` (24 lines), `data.hex` (5), `hazard_test.bin` (17),
  `hazard_data.hex` (5, mem[0]=9).

## Tasks

### 1. Bring in reusable modules (copy from `previous_assignment_codebase/Code/`)

- `alu.v`, `alu_control_unit.v`, `immgen_unit.v` — copy as-is.
- `control_unit.v` — copy; **already supports the full ISA**: R-type (`0110011`)→`ALUOp=10`,
  BRANCH (`1100011`)→`ALUOp=01`. `alu_control_unit` decodes funct3=000+instr[30]→ADD/SUB for
  `add`, and funct3=100/101→SLT for `blt`/`bge`. So `add`, `blt`, `bge` are all already
  handled — confirm, no change expected.
- `instruction_memory.v` — copy; ports `PC → instruction`, fetch `mem[PC[9:2]]`. Grading uses
  **two unknown additional programs** and forbids hardcoding (assignment §4), so size the
  `$readmemb` range generously (e.g. fill the whole `mem[0:255]`, or pad the bin) instead of
  hardcoding 0–23/0–16 for the two known programs only.
- `data_memory.v` — copy. **Note its real ports include `clk` and `mem_read`** (Table 2 omits
  both): `clk, addr, write_data, mem_read, mem_write → read_data`, with `read_data` gated to 0
  when `mem_read=0`. `$readmemh` switches between `data.hex` and `hazard_data.hex`.

### 2. Muxes

- `mux32.v` — 2-to-1 32-bit (rename/port of existing `mux_32_2to1.v`): used for ALUSrc
  (rData2_fwd vs imm) and any 2-way select.
- `mux32_3.v` — 3-to-1 32-bit for forwarding: `00`→ID/EX reg data, `10`→EX/MEM `alu_out`,
  `01`→MEM/WB write-back data (matches Table 3 encoding).

### 3. Pipeline registers (4 skeletons)

Standard pattern: `always @(posedge clk or negedge reset_n)`; on `!reset_n` clear all
outputs; else latch `*_in`→`*_out`.

- `reg_if_id.v`: add `flush` (clears `PC_out`/`instruction_out` → NOP) and `IF_IDWrite`
  (when 0, **hold** previous value for stall). Priority: reset > flush > (IF_IDWrite? load : hold).
- `reg_id_ex.v`: `flush` clears **all control signals + data** (insert bubble). No write-enable.
- `reg_ex_mem.v`, `reg_mem_wb.v`: plain latches — **no flush, no stall** (explain in report why).

### 4. Forwarding unit (`forwarding_unit.v`)

Combinational, per textbook (Table 3). For each of Rs1/Rs2:

- EX hazard → `2'b10`: `EX_MEM_RegWrite && EX_MEM_RegisterRd!=0 && EX_MEM_RegisterRd==ID_EX_Rs`.
- MEM hazard → `2'b01`: `MEM_WB_RegWrite && MEM_WB_RegisterRd!=0 && MEM_WB_RegisterRd==ID_EX_Rs`
  **and not** already satisfied by the EX hazard (priority to EX/most-recent).
- else `2'b00`. Drives `ForwardA`/`ForwardB`.

### 5. Hazard detection unit (`hazard_detection_unit.v`)

Combinational:

- **Load-use stall:** `ID_EX_MemRead && (ID_EX_RegisterRd==IF_ID_Rs1 || ==IF_ID_Rs2)`
  → `PCWrite=0`, `IF_IDWrite=0`, `ID_EX_Flush=1` (bubble), else those =1/1/0.
  Note `PCWrite` is *output by this unit* and feeds the `PCWrite` port of `pc_register`
  directly (the register holds when `PCWrite=0`) — there is no external PC-hold mux.
- **Control hazard:** `BranchTaken` → `IF_ID_Flush=1` **and** `ID_EX_Flush=1` (flush the 2
  wrongly-fetched instructions). Default flushes = 0.
  `BranchTaken` comes **directly from `next_pc_logic`**, which we feed the EX-stage PC/flags;
  because the branch is resolved in EX, a taken branch flushes 2 stages (IF/ID + ID/EX). See
  Task 6.

### 6. Top module (`pipeline_datapath.v`) — the core integration

Wire the 5 stages with the registers above:

- **IF:** `PC_register` **has a `PCWrite` port**, so the hazard unit's `PCWrite` drives it
  directly — no external PC-source mux. The register holds the PC for a load-use stall when
  `PCWrite=0`. Feed `next_pc_logic` **both** PCs it needs: `if_PC =` current `PC` (for the
  sequential `if_PC+4`) and `ex_PC =` `ID_EX.PC` (for the branch target `ex_PC + (imm<<1)`),
  plus the EX-stage `Branch`/`funct3`/`Z`/`alu_out`/`imm` (carry the PC down the pipeline
  registers). `next_pc_logic` outputs the correct `next_PC` **and** `BranchTaken` directly, so
  route `next_pc_logic.next_PC` straight into `PC_register.next_PC` and `BranchTaken` straight
  into the hazard unit. Then `Instruction_memory` → `Reg_if_id`.
- **ID:** decode fields from `Reg_if_id.instruction_out`; `Control_unit`, `ImmGen_unit`, `Rf`
  (write port driven by WB); feed `Hazard_detection_unit`; → `Reg_id_ex` (with `ID_EX_Flush`).
- **EX:** `Forwarding_unit`; two `mux32_3` (ForwardA/B) → ALU input A and the rData2 path;
  `mux32`(ALUSrc) picks imm for B; `ALU_control_unit`+`alu`; produce `alu_out`,`Z`; the EX-stage
  `PC`/`Branch`/`funct3`/`imm` + `Z`/`alu_out` drive the IF branch logic above; store-data =
  forwarded rData2; → `Reg_ex_mem`.
- **MEM:** `Data_memory`(`clk`, `addr`=alu_out, `write_data`=EX/MEM store data,
  `mem_read`/`mem_write` from EX/MEM control) → `Reg_mem_wb`.
- **WB:** `mux32`(MemToReg: mem read vs alu_out) → `wb_data` to `Rf.wData`/`wReg`, and to
  the forwarding MEM/WB input.
- **WB→ID RAW (3-apart):** the provided `rf` writes on **`negedge clk`**, so a value written
  back in WB (falling edge, mid-cycle) is already visible to the same-cycle ID read and is
  latched correctly into ID/EX at the next posedge. The 3-apart WB→ID RAW is therefore
  resolved by the register file itself — no WB→ID bypass mux is added. (Justify this negedge
  choice in the report.)

### 7. Testbench (`tb_pipeline_datapath.v`)

- Generate `clk` (10ns) and active-low `reset_n`, run enough cycles for each program.
- Observe per spec: `Data_memory` `read_data`/`mem[]` (sorted array), `PC`, and flush/stall
  signals; dump `waveform.vcd` (add memory/regs explicitly like the old tb).
- Support both programs: parameterize `$readmemb`/`$readmemh` (define + recompile, or two tbs).

## Verification

```
cd 5-stage-pipelined-datapath/Code
# sort program
iverilog -o sim_sort.vvp tb_pipeline_datapath.v *.v   # ensure sort.bin/data.hex selected
vvp sim_sort.vvp
# hazard program (switch readmem targets to hazard_test.bin / hazard_data.hex)
iverilog -o sim_haz.vvp tb_pipeline_datapath.v *.v
vvp sim_haz.vvp
gtkwave waveform.vcd
```

- **sort.bin:** final `Data_memory.mem[0..4]` must be the sorted array — identical to the
  single-cycle result in `previous_assignment_codebase/Code/sim.log` (only timing differs).
- **hazard_test.bin:** decode all 17 instructions, identify each intended hazard
  (EX/MEM forward, load-use stall at the `lw`→`add` pair, branch flush at the `beq`), and
  confirm via memory contents, PC progression, and asserted flush/stall signals.

## Report (`report.pdf`) — required sections

Problem statement; design spec; **Implementation (20%)**: hazard types handled + which unit

- why load-use still needs a stall despite forwarding, why flush is needed for IF/ID & ID/EX
  but not EX/MEM & MEM/WB, and whether both flushes would still be needed if branches resolved
  in ID; **Verification (30%)**: sort comparison vs single-cycle + per-instruction hazard
  analysis of `hazard_test.bin`. Acknowledge AI use. Zip as
  `Computer_Architecture_Assignment7_<ID>_<Name>.zip` with the 18 `.v` files + `report.pdf`
  (do not include bins/hex unless modified).

## Notes / gotchas

- Branch is resolved in **EX** (we feed the EX-stage PC/flags into `next_pc_logic`), so a taken
  branch flushes **two** stages (IF/ID + ID/EX) — drives the report question about ID-stage
  resolution.
- The provided `next_pc_logic.v` has **`if_PC` + `ex_PC` ports and a `BranchTaken` output**
  (matching assignment Table 2). It builds the sequential PC from `if_PC` and the branch
  target from `ex_PC`, and outputs `BranchTaken` directly — we route its `next_PC` to the PC
  register and its `BranchTaken` to the hazard unit; nothing is synthesized by hand.
- The provided `pc_register.v` **has a `PCWrite` port** — the load-use stall holds the PC by
  driving `PCWrite=0` into the register; no external PC-source mux is used.
- `rf.v` writes on **negedge**, so a WB write is visible to the same-cycle ID read; the
  3-apart WB→ID RAW self-resolves with no extra bypass mux.
- Forwarding muxes feed both ALU operands **and** the branch comparison in EX.
