5-Stage Pipelined Datapath Design

1. Functional Description

- The goal of this assignment is to implement a 5-stage pipelined datapath based on the single-cycle datapath implemented in the previous assignment.
- The datapath to be implemented includes a hazard detection unit and a forwarding unit to handle pipeline hazards.
- This assignment is based on the pipelined datapath concepts covered in Chapters 4-4 to 4-6 of the lecture material.
- To implement the pipelined datapath, pipeline registers are added between stages to store the required values and control signals.
- In addition, a hazard detection unit and a forwarding unit are included to detect pipeline hazards and resolve them through forwarding, register flushing, or stalling.
- The provided modules and files are summarized in Table 1.
- Although some modules are provided as complete code and have the same names as in the previous assignment, their internal logic has been modified.
- Therefore, do not simply reuse the corresponding modules from the previous assignment.
- After implementing the pipelined datapath, you will verify its functionality by running a simple sorting program and a hazard-focused test program.
- The sorting program is the same program used in the previous assignment (`sort.bin`).
- The second program is a hazard-focused test program (`hazard.bin`) designed to verify the hazard detection and forwarding logic discussed in class.
- It includes the `add` instruction, which was not used in the previous assignment.
- If the control logic implemented in your previous assignment does not handle the `add` instruction, you must update it accordingly.
- The set of instructions that must be supported in this assignment is: `add`, `addi`, `lw`, `sw`, `beq`, `blt`, and `bge`.
- If you modify the provided programs or add any additional instructions, you must implement the corresponding control logic and clearly describe the changes in your report.

Table 1. Provided Modules

| **File name**             | **Unit role**                                                                                                               | **Provided type**                                                             |
| ------------------------- | --------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `pc_register.v`           | Stores and updates the current PC value                                                                                     | Complete code (Both module header and module body are provided)               |
| `next_pc_logic.v`         | Calculates the next PC value and selects either the sequential PC or the branch target based on whether the branch is taken | Complete code (Both module header and module body are provided)               |
| `rf.v`                    | Stores and provides register values                                                                                         | Complete code (Both module header and module body are provided)               |
| `instruction_memory.v`    | Outputs the instruction corresponding to the current PC                                                                     | Reuse from previous assignment                                                |
| `control_unit.v`          | Generates control signals from opcode                                                                                       | Reuse from previous assignment                                                |
| `immgen_unit.v`           | Generates extended immediate values from instruction                                                                        | Reuse from previous assignment                                                |
| `alu_control_unit.v`      | Determines ALU operation from ALUOp and function fields                                                                     | Reuse from previous assignment                                                |
| `alu.v`                   | Performs arithmetic and logical operations                                                                                  | Reuse from previous assignment                                                |
| `data_memory.v`           | Stores and provides data for load/store operations                                                                          | Reuse from previous assignment                                                |
| `mux32.v`                 | Selects one of two 32bit-inputs                                                                                             | Implement as needed                                                           |
| `mux32_3.v`               | Selects one of three 32-bit inputs                                                                                          | Implement as needed                                                           |
| `reg_if_id.v`             | Stores ID stage values and control signals for the ID/EX pipeline boundary                                                  | Skeleton code (Only module header is provided. You need to complete the code) |
| `reg_id_ex.v`             | Stores ID stage values and control signals at the ID/EX pipeline stage boundary                                             | Skeleton code (Only module header is provided. You need to complete the code) |
| `reg_ex_mem.v`            | Stores EX stage values and control signals at the EX/MEM pipeline stage boundary                                            | Skeleton code (Only module header is provided. You need to complete the code) |
| `reg_mem_wb.v`            | Stores MEM stage values and control signals at the MEM/WB pipeline stage boundary                                           | Skeleton code (Only module header is provided. You need to complete the code) |
| `hazard_detection_unit.v` | Detects load-use hazards and control hazards, and generates pipeline stall and register flush control signals.              | Skeleton code (Only module header is provided. You need to complete the code) |
| `forwarding_unit.v`       | Detects EX and MEM hazards and generate forwarding signal                                                                   | Skeleton code (Only module header is provided. You need to complete the code) |
| `pipeline_datapath.v`     | Top module of the pipelined datapath                                                                                        | Skeleton code (Only module header is provided. You need to complete the code) |

2. Verilog Implementation

Design Specification

At the end of this section, inputs and outputs of each module are summarized in Table 2. However, detailed module descriptions are not repeated for the modules that were already introduced in the previous assignment proposal.

- **Hierarchical Design (`pipeline_datapath.v`):** The top module receives `clk` and `reset_n` as input signals. There is no dedicated output port in the top module. Therefore, you should verify the sorting result by observing internal signals of the instantiated submodules during simulation. For example, you may check `read_data[31:0]` in `data_memory`.
- **IF/ID pipeline register (`reg_if_id.v`):** Receives `clk`, `reset_n`, `IF_IDWrite`, `flush`, `PC_in[31:0]`, and `instruction_in[31:0]` as input signals, and outputs `PC_out[31:0]` and `instruction_out[31:0]`. It stores the outputs of the IF stage at the IF/ID pipeline stage boundary. When `IF_IDWrite` is deasserted, the register holds its previous value for stalling; when `flush` is asserted, its outputs are cleared.
- **ID/EX pipeline register (`reg_id_ex.v`):** Receives control signals, register read data, immediate value, register indices, and instruction fields generated in the ID stage, and stores them for the EX stage. When `flush` is asserted, all stored control signals and data values are cleared to insert a bubble.
- **EX/MEM pipeline register (`reg_ex_mem.v`):** Receives the ALU result, store data, destination register number, and memory/write-back control signals from the EX stage. It stores these values for use in the MEM stage.
- **MEM/WB pipeline register (`reg_mem_wb.v`):** Receives the memory read data, ALU result, destination register number, and write-back control signals from the MEM stage. It stores these values and passes them to the WB stage.
- **Forwarding unit (`forwarding_unit.v`):** Detects EX or MEM hazards using register source information from the ID/EX register and destination information from the EX/MEM and MEM/WB registers (`ID_EX_RegisterRs(1,2)`, `EX_MEMRegWrite`, `EX_MEMRegisterRd`, `MEM_WB_RegWrite`, `MEM_WB_RegisterRd`). Generates `ForwardA` and `ForwardB` control signals to select appropriate forwarded operands for the ALU. Forwarding conditions are summarized in Table 3.
- **Hazard detection unit (`hazard_detection_unit.v`):** Receives hazard-related information from the IF/ID and ID/EX registers to detect load-use hazards. If detected, it de-asserts `PCWrite` and `IF_IDWrite` and asserts `ID_EX_Flush` (stalling the pipeline for one cycle). It also receives `Branch Taken` to handle control hazards by generating flush signals (`IF_ID_Flush`, `ID_EX_Flush`) when a branch is taken.
- **Testbench (`tb_pipeline_datapath.v`):** Should generate the `clk` and `reset_n` signals and initialize the PC to 0. Must support testing both `sort.bin` and `hazard_test.bin`. Modify `$readmemb` statements or write two separate testbenches.

Table 2. Input and Output Signals of Modules

| **Module Name**           | **Type** | **Name**             | **Bit width** | **Description**                                                   |
| ------------------------- | -------- | -------------------- | ------------- | ----------------------------------------------------------------- |
| **pipeline_datapath**     | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Reset signal. Active low                                          |
| **PC_register**           | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Reset signal. Active low                                          |
|                           | Input    | `next_PC`            | 31            | Next PC value                                                     |
|                           | Input    | `PCWrite`            | 1             | Write enable signal for updating the PC register                  |
|                           | Output   | `PC`                 | 31            | Current PC value                                                  |
| **Instruction_memory**    | Input    | `PC`                 | 31            | Address of the instruction to be fetched                          |
|                           | Output   | `instruction`        | 31            | 32-bit instruction to be executed                                 |
| **Next_pc_logic**         | Input    | `if_PC`              | 32            | Current PC value from pc_register                                 |
|                           | Input    | `ex_PC`              | 32            | PC value from the EX stage branch instruction                     |
|                           | Input    | `imm`                | 32            | immediate value from immediate generator                          |
|                           | Input    | `Branch`             | 1             | Branch signal from control unit                                   |
|                           | Input    | `funct3`             | 3             | Funct3 value from instruction[31:0]                               |
|                           | Input    | `Z`                  | 1             | Zero flag from ALU                                                |
|                           | Input    | `alu_out`            | 32            | ALU result from ALU                                               |
|                           | Output   | `next_PC`            | 32            | Next PC value                                                     |
|                           | Output   | `BranchTaken`        | 1             | Indicate whether branch is taken                                  |
| **Control unit**          | Input    | `opcode`             | 7             | Opcode field extracted from instruction[6:0]                      |
|                           | Output   | `Branch`             | 1             | Indicates whether the current instruction is a branch instruction |
|                           | Output   | `MemRead`            | 1             | Enables data memory read operation                                |
|                           | Output   | `MemToReg`           | 1             | Select memory read data as register write-back data               |
|                           | Output   | `ALUOP`              | 2             | Encoded signal used by the ALU control unit                       |
|                           | Output   | `Mem_Write`          | 1             | Enables data memory write operation                               |
|                           | Output   | `ALUSrc`             | 1             | Selects the second ALU operand                                    |
|                           | Output   | `RegWrtie`           | 1             | Enables write operation to the register file                      |
| **rf**                    | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `we`                 | 1             | Write enable. Active high                                         |
|                           | Input    | `wReg`               | 5             | Write register address                                            |
|                           | Input    | `rRegl`              | 5             | Read register address 1 (for rs1)                                 |
|                           | Input    | `rReg2`              | 5             | Read register address 2 (for rs2)                                 |
|                           | Input    | `wData`              | 32            | Write data                                                        |
|                           | Output   | `rDatal`             | 32            | Read data (rs1)                                                   |
|                           | Output   | `rData2`             | 32            | Read data (rs2)                                                   |
| **ImmGen unit**           | Input    | `instruction`        | 32            | Instruction from instruction_memory                               |
|                           | Output   | `imm`                | 32            | Extended immediate                                                |
| **ALU**                   | Input    | `A, B`               | 32            | Input values                                                      |
|                           | Input    | `opcode`             | 4             | Operation code                                                    |
|                           | Output   | `alu_out`            | 32            | Operation result                                                  |
|                           | Output   | `C, N, Z, V`         | 1-bit each    | Status flags                                                      |
| **ALU control unit**      | Input    | `ALUOP`              | 2             | Encoded signal from the control unit                              |
|                           | Input    | `funct3`             | 3             | Funct3 field from instruction[14:12]                              |
|                           | Input    | `instr_30th_bit`     | 1             | Used to distinguish specific ALU operations                       |
|                           | Output   | `ALU_opcode`         | 4             | ALU operation signal                                              |
| **Data_memory**           | Input    | `addr`               | 32            | Address used to access data memory                                |
|                           | Input    | `write_data`         | 32            | Data to be written                                                |
|                           | Input    | `mem_write`          | 1             | Write enable signal                                               |
|                           | Output   | `read_data`          | 32            | Data read from data memory                                        |
| **Reg_if_id**             | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Active low reset signal                                           |
|                           | Input    | `IF_IDWrite`         | 1             | Write enable signal for the IF/ID pipeline register               |
|                           | Input    | `flush`              | 1             | Flush signal                                                      |
|                           | Input    | `PC_in`              | 32            | PC value from the IF stage                                        |
|                           | Input    | `instruction_in`     | 32            | Instruction fetched in the IF stage                               |
|                           | Output   | `PC_out`             | 32            | Stored PC value passed to the ID stage                            |
|                           | Output   | `instruction_out`    | 32            | Stored instruction passed to the ID stage                         |
| **Reg_id_ex**             | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Active low reset signal                                           |
|                           | Input    | `flush`              | 1             | Flush signal                                                      |
|                           | Input    | `Branch_in`          | 1             | Branch control signal from the ID stage                           |
|                           | Input    | `MemRead_in`         | 1             | Data memory read control signal from the ID stage                 |
|                           | Input    | `MemToReg_in`        | 1             | Write back selection control signal from the ID stage             |
|                           | Input    | `ALUOp_in`           | 2             | Encoded ALU control signal from the ID stage                      |
|                           | Input    | `MemWrite_in`        | 1             | Data memory write control signal from the ID stage                |
|                           | Input    | `ALUSrc_in`          | 1             | ALU source selection control signal from the ID stage             |
|                           | Input    | `RegWrite_in`        | 1             | Register file write enable signal from the ID stage               |
|                           | Input    | `PC_in`              | 32            | PC value from the ID stage                                        |
|                           | Input    | `rDatal_in`          | 32            | First register read data from the ID stage                        |
|                           | Input    | `rData2_in`          | 32            | Second register read data from the ID stage                       |
|                           | Input    | `imm_in`             | 32            | Immediate value generated in the ID stage                         |
|                           | Input    | `rs1_in`             | 5             | Source register 1 index from the instruction                      |
|                           | Input    | `rs2_in`             | 5             | Source register 2 index from the instruction                      |
|                           | Input    | `rd_in`              | 5             | Destination register index from the instruction                   |
|                           | Input    | `funct3_in`          | 3             | funct3 field from the instruction                                 |
|                           | Input    | `instr_30th_bit_in`  | 1             | 30th bit of the instruction used for ALU control                  |
|                           | Output   | `Branch_out`         | 1             | Stored branch control signal for the EX stage                     |
|                           | Output   | `MemRead_out`        | 1             | Stored memory read control signal for the EX stage                |
|                           | Output   | `MemToReg_out`       | 1             | Stored write back selection control signal for the EX stage       |
|                           | Output   | `ALUOp_out`          | 2             | Stored encoded ALU control signal for the EX stage                |
|                           | Output   | `MemWrite_out`       | 1             | Stored memory write control signal for the EX stage               |
|                           | Output   | `ALUSrc_out`         | 1             | Stored ALU source selection control signal for the EX stage       |
|                           | Output   | `RegWrite_out`       | 1             | Stored register file write enable signal for later stages         |
|                           | Output   | `PC_out`             | 32            | Stored PC value passed to the EX stage                            |
|                           | Output   | `rDatal_out`         | 32            | Stored first operand value passed to the EX stage                 |
|                           | Output   | `rData2_out`         | 32            | Stored second operand value passed to the EX stage                |
|                           | Output   | `imm_out`            | 32            | Stored immediate value passed to the EX stage                     |
|                           | Output   | `rs1_out`            | 5             | Stored source register 1 index                                    |
|                           | Output   | `rs2_out`            | 5             | Stored source register 2 index                                    |
|                           | Output   | `rd_out`             | 5             | Stored destination register index                                 |
|                           | Output   | `funct3_out`         | 3             | Stored funct3 field                                               |
|                           | Output   | `instr_30th_bit_out` | 1             | 30th bit of the instruction                                       |
| **Reg_ex_mem**            | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Active low reset signal                                           |
|                           | Input    | `MemRead_in`         | 1             | Memory read control signal                                        |
|                           | Input    | `MemToReg_in`        | 1             | Write back selection control signal                               |
|                           | Input    | `MemWrite_in`        | 1             | Memory write control signal                                       |
|                           | Input    | `RegWrite_in`        | 1             | Register file write enable signal                                 |
|                           | Input    | `alu_out_in`         | 32            | ALU result from the EX stage                                      |
|                           | Input    | `write_data_in`      | 32            | Store data value passed to the MEM stage                          |
|                           | Input    | `rd_in`              | 5             | Destination register index from the EX stage                      |
|                           | Output   | `MemRead_out`        | 1             | Stored memory read control signal                                 |
|                           | Output   | `MemToReg_out`       | 1             | Stored write back selection control signal                        |
|                           | Output   | `MemWrite_out`       | 1             | Stored memory write control signal                                |
|                           | Output   | `RegWrite_out`       | 1             | Stored register file write enable signal                          |
|                           | Output   | `alu_out_out`        | 32            | Stored ALU result passed to the MEM stage                         |
|                           | Output   | `write_data_out`     | 32            | Stored data to be written into data memory                        |
|                           | Output   | `rd_out`             | 5             | Stored destination register index passed to the MEM stage         |
| **Reg_mem_wb**            | Input    | `clk`                | 1             | Clock signal                                                      |
|                           | Input    | `reset_n`            | 1             | Active low reset signal                                           |
|                           | Input    | `MemToReg_in`        | 1             | Write back selection control signal                               |
|                           | Input    | `RegWrite_in`        | 1             | Register file write enable signal                                 |
|                           | Input    | `read_data_in`       | 32            | Data read from data memory                                        |
|                           | Input    | `alu_out_in`         | 32            | ALU result forwarded from the MEM stage                           |
|                           | Input    | `rd_in`              | 5             | Destination register index from the MEM stage                     |
|                           | Output   | `MemToReg_out`       | 1             | Stored write back selection control signal                        |
|                           | Output   | `RegWrite_out`       | 1             | Stored register file write enable signal                          |
|                           | Output   | `read_data_out`      | 32            | Stored memory read data passed to the WB stage                    |
|                           | Output   | `alu_out_out`        | 32            | Stored ALU result passed to the WB stage                          |
|                           | Output   | `rd_out`             | 5             | Stored destination register index passed to the WB stage          |
| **Hazard_detection_unit** | Input    | `IF_ID_RegisterRs1`  | 5             | First source register index (IF/ID)                               |
|                           | Input    | `IF_ID_RegisterRs2`  | 5             | Second source register index (IF/ID)                              |
|                           | Input    | `ID_EX_MemRead`      | 1             | Indicates if instruction in ID/EX is a load                       |
|                           | Input    | `ID_EX_RegisterRd`   | 5             | Destination register index (ID/EX)                                |
|                           | Input    | `Branch_Taken`       | 1             | Indicate whether branch is taken                                  |
|                           | Output   | `PCWrite`            | 1             | Controls whether PC is updated or held                            |
|                           | Output   | `IF_IDWrite`         | 1             | Controls whether IF/ID is updated or held                         |
|                           | Output   | `IF_ID_Flush`        | 1             | Flush signal for IF_ID register                                   |
|                           | Output   | `ID_EX_Flush`        | 1             | Flush signal for ID_EX register                                   |
| **Forwarding_unit**       | Input    | `EX_MEM_RegWrite`    | 1             | Indicates if EX/MEM instruction writes back                       |
|                           | Input    | `EX_MEM_RegisterRd`  | 5             | Destination register index (EX/MEM)                               |
|                           | Input    | `MEM_WB_RegWrite`    | 1             | Indicates if MEM/WB instruction writes back                       |
|                           | Input    | `MEM_WB_RegisterRd`  | 5             | Destination register index (MEM/WB)                               |
|                           | Input    | `ID_EX_RegisterRs1`  | 5             | First source register index (ID/EX)                               |
|                           | Input    | `ID_EX_RegisterRs2`  | 5             | Second source register index (ID/EX)                              |
|                           | Output   | `ForwardA`           | 2             | Select signal for forwarding to ALU input A                       |
|                           | Output   | `ForwardB`           | 2             | Select signal for forwarding to ALU input B                       |

Table 3. Forwarding Conditions

| **MUX control**  | **Source**      | **Explanation**                                                                 |
| ---------------- | --------------- | ------------------------------------------------------------------------------- |
| `ForwardA=2'b00` | ID/EX register  | The first ALU operand(A) comes from the register file (ID/EX register)          |
| `ForwardA=2'b10` | EX/MEM register | The first ALU operand(A) is forwarded from the previous ALU result              |
| `ForwardA=2'b01` | MEM/WB register | The first ALU operand(A) is forwarded from data memory or an earlier ALU result |
| `ForwardB=2'b00` | ID/EX register  | The first ALU operand(B) comes from the register file (ID/EX register)          |
| `ForwardB=2'b10` | EX/MEM register | The first ALU operand(B) is forwarded from the previous ALU result              |
| `ForwardB=2'b01` | MEM/WB register | The first ALU operand(B) is forwarded from data memory or an earlier ALU result |

3. Required Submissions

Report

Your report must include the following sections:

- Problem statement.
- Design specification.
- **Your implementation (20%):** Explain which types of hazards can be handled by your implemented datapath. For each hazard type, describe in detail which unit handles it and how it is resolved. Explain why a stall is still required even when forwarding is implemented for a load-use hazard. Explain why flush signals are required for the IF/ID and ID/EX pipeline registers, but not for the EX/MEM and MEM/WB registers. Discuss whether flushing both registers would still be necessary if branch decisions were made in the ID stage instead of the EX stage.
- **Verification (30%):** When executing `sort.bin`, compare your pipelined datapath with the single-cycle datapath, detailing expectations, observations, and an analysis of the results. Analyze all machine code instructions in `hazard_test.bin`, explain the intended hazard for each, and verify handling by observing memory contents, PC value, and flush signals.

Zip File Submission

Compress the following files into `Computer_Architecture_Assignment7_StudentID_Name.zip` and submit via KLAS:

- `pipeline_datapath.v`
- `pc_register.v`
- `instruction_memory.v`
- `next_pc_logic.v`
- `control_unit.v`
- `rf.v`
- `immgen_unit.v`
- `alu.v`
- `alu_control_unit.v`
- `data_memory.v`
- `mux32.v`
- `mux32_3.v`
- `reg_if_id.v`
- `reg_id_ex.v`
- `reg_ex_mem.v`
- `reg_mem_wb.v`
- `hazard_detection_unit.v`
- `forwarding_unit.v`
- `report.pdf`

(Note: Do not submit `sort.bin`, `data.hex`, `hazard_test.bin`, or `hazard_data.hex` unless you modified them; if modified, describe changes in your report.)

- **Policies:** Late submissions are accepted up to 3 days after the deadline with a 20% penalty. No submissions accepted after. AI use is permitted if acknowledged and usage is detailed in the report.

4. Grading Criteria

The assignment is worth 100 points.

- **Your design (50%):** Correct Verilog codes without syntax error, and quality of the report.
- **Verification (50%):** Tested using two additional programs using only the required instructions (or extra implemented instructions). The implementation must not be hardcoded specifically for the provided sorting program.
