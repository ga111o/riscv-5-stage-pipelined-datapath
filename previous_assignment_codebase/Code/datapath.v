`timescale 1ns/1ps

// Top-level single-cycle datapath.
// Instantiates all sub-modules and wires them together so that one RISC-V
// instruction is fetched, decoded, executed, accessed memory, and written back
// every clock cycle.
module datapath(
    input clk,
    input reset_n
);

    // -----------------------------------------------------------------------
    // PC and instruction fetch
    // -----------------------------------------------------------------------
    wire [31:0] PC;
    wire [31:0] next_PC;
    wire [31:0] instruction;

    PC_register u_pc (
        .clk     (clk),
        .reset_n (reset_n),
        .next_PC (next_PC),
        .PC      (PC)
    );

    Instruction_memory u_imem (
        .PC          (PC),
        .instruction (instruction)
    );

    // -----------------------------------------------------------------------
    // Instruction field decode
    // -----------------------------------------------------------------------
    wire [6:0] opcode  = instruction[6:0];
    wire [4:0] rd      = instruction[11:7];
    wire [2:0] funct3  = instruction[14:12];
    wire [4:0] rs1     = instruction[19:15];
    wire [4:0] rs2     = instruction[24:20];
    wire       instr30 = instruction[30]; // funct7[5]

    // -----------------------------------------------------------------------
    // Main control unit
    // -----------------------------------------------------------------------
    wire       Branch;
    wire       MemRead;
    wire       MemToReg;
    wire [1:0] ALUOp;
    wire       MemWrite;
    wire       ALUSrc;
    wire       RegWrite;

    Control_unit u_ctrl (
        .opcode   (opcode),
        .Branch   (Branch),
        .MemRead  (MemRead),
        .MemToReg (MemToReg),
        .ALUOp    (ALUOp),
        .MemWrite (MemWrite),
        .ALUSrc   (ALUSrc),
        .RegWrite (RegWrite)
    );

    // -----------------------------------------------------------------------
    // Immediate generator
    // -----------------------------------------------------------------------
    wire [31:0] imm;

    ImmGen_unit u_immgen (
        .instruction (instruction),
        .imm         (imm)
    );

    // -----------------------------------------------------------------------
    // ALU control
    // -----------------------------------------------------------------------
    wire [3:0] ALU_opcode;

    ALU_control_unit u_alu_ctrl (
        .ALUOp          (ALUOp),
        .funct3         (funct3),
        .instr_30th_bit (instr30),
        .ALU_opcode     (ALU_opcode)
    );

    // -----------------------------------------------------------------------
    // Register file
    // -----------------------------------------------------------------------
    wire [31:0] reg_rdata1;
    wire [31:0] reg_rdata2;
    wire [31:0] wb_data; // data written back to rd

    rf u_rf (
        .clk   (clk),
        .we    (RegWrite),
        .wReg  (rd),
        .rReg1 (rs1),
        .rReg2 (rs2),
        .wData (wb_data),
        .rData1 (reg_rdata1),
        .rData2 (reg_rdata2)
    );

    // -----------------------------------------------------------------------
    // ALU and its operand B mux (rs2 vs. immediate)
    // -----------------------------------------------------------------------
    wire [31:0] alu_b;
    wire [31:0] alu_out;
    wire        alu_C, alu_N, alu_Z, alu_V;

    mux_32_2to1 u_mux_alu_src (
        .a   (reg_rdata2),
        .b   (imm),
        .sel (ALUSrc),
        .out (alu_b)
    );

    alu u_alu (
        .A       (reg_rdata1),
        .B       (alu_b),
        .opcode  (ALU_opcode),
        .alu_out (alu_out),
        .C       (alu_C),
        .N       (alu_N),
        .Z       (alu_Z),
        .V       (alu_V)
    );

    // -----------------------------------------------------------------------
    // Data memory
    // -----------------------------------------------------------------------
    wire [31:0] mem_rdata;

    Data_memory u_dmem (
        .clk        (clk),
        .addr       (alu_out),
        .write_data (reg_rdata2),
        .mem_read   (MemRead),
        .mem_write  (MemWrite),
        .read_data  (mem_rdata)
    );

    // -----------------------------------------------------------------------
    // Write-back mux: ALU result vs. memory read data
    // -----------------------------------------------------------------------
    mux_32_2to1 u_mux_wb (
        .a   (alu_out),
        .b   (mem_rdata),
        .sel (MemToReg),
        .out (wb_data)
    );

    // -----------------------------------------------------------------------
    // Next PC logic
    // -----------------------------------------------------------------------
    Next_pc_logic u_npc (
        .PC      (PC),
        .imm     (imm),
        .Branch  (Branch),
        .funct3  (funct3),
        .Z       (alu_Z),
        .alu_out (alu_out),
        .next_PC (next_PC)
    );

endmodule
