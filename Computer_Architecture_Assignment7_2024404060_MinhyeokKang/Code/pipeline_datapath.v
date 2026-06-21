`timescale 1ns/1ps

module Pipeline_datapath(
    input clk,
    input reset_n
);

    wire        PCWrite;
    wire        IF_IDWrite;
    wire        IF_ID_Flush;
    wire        ID_EX_Flush;
    wire        BranchTaken;
    wire [1:0]  ForwardA;
    wire [1:0]  ForwardB;

    wire [31:0] PC;
    wire [31:0] next_PC;
    wire [31:0] instruction;

    PC_register u_pc (
        .clk     (clk),
        .reset_n (reset_n),
        .PCWrite (PCWrite),
        .next_PC (next_PC),
        .PC      (PC)
    );

    Instruction_memory u_imem (
        .PC          (PC),
        .instruction (instruction)
    );

    wire        idex_Branch, idex_MemRead, idex_MemToReg, idex_MemWrite;
    wire        idex_ALUSrc, idex_RegWrite;
    wire [1:0]  idex_ALUOp;
    wire [31:0] idex_PC, idex_rData1, idex_rData2, idex_imm;
    wire [4:0]  idex_rs1, idex_rs2, idex_rd;
    wire [2:0]  idex_funct3;
    wire        idex_instr30;

    wire [31:0] alu_out;
    wire        alu_C, alu_N, alu_Z, alu_V;

    next_pc_logic u_npc (
        .if_PC       (PC),
        .ex_PC       (idex_PC),
        .imm         (idex_imm),
        .Branch      (idex_Branch),
        .funct3      (idex_funct3),
        .Z           (alu_Z),
        .alu_out     (alu_out),
        .next_PC     (next_PC),
        .BranchTaken (BranchTaken)
    );

    wire [31:0] ifid_PC;
    wire [31:0] ifid_instr;

    Reg_if_id u_if_id (
        .clk             (clk),
        .reset_n         (reset_n),
        .IF_IDWrite      (IF_IDWrite),
        .flush           (IF_ID_Flush),
        .PC_in           (PC),
        .instruction_in  (instruction),
        .PC_out          (ifid_PC),
        .instruction_out (ifid_instr)
    );

    wire [6:0] id_opcode  = ifid_instr[6:0];
    wire [4:0] id_rd      = ifid_instr[11:7];
    wire [2:0] id_funct3  = ifid_instr[14:12];
    wire [4:0] id_rs1     = ifid_instr[19:15];
    wire [4:0] id_rs2     = ifid_instr[24:20];
    wire       id_instr30 = ifid_instr[30];

    wire       id_Branch, id_MemRead, id_MemToReg, id_MemWrite;
    wire       id_ALUSrc, id_RegWrite;
    wire [1:0] id_ALUOp;

    Control_unit u_ctrl (
        .opcode   (id_opcode),
        .Branch   (id_Branch),
        .MemRead  (id_MemRead),
        .MemToReg (id_MemToReg),
        .ALUOp    (id_ALUOp),
        .MemWrite (id_MemWrite),
        .ALUSrc   (id_ALUSrc),
        .RegWrite (id_RegWrite)
    );

    wire [31:0] id_imm;
    ImmGen_unit u_immgen (
        .instruction (ifid_instr),
        .imm         (id_imm)
    );

    wire [31:0] id_rData1, id_rData2;
    wire [31:0] wb_data;          // WB-stage write-back data (declared in WB)
    wire        memwb_RegWrite;   // WB-stage RegWrite (declared in WB)
    wire [4:0]  memwb_rd;         // WB-stage destination (declared in WB)

    Rf u_rf (
        .clk    (clk),
        .we     (memwb_RegWrite),
        .wReg   (memwb_rd),
        .rReg1  (id_rs1),
        .rReg2  (id_rs2),
        .wData  (wb_data),
        .rData1 (id_rData1),
        .rData2 (id_rData2)
    );

    Hazard_detection_unit u_hazard (
        .ID_EX_MemRead     (idex_MemRead),
        .ID_EX_RegisterRd  (idex_rd),
        .IF_ID_RegisterRs1 (id_rs1),
        .IF_ID_RegisterRs2 (id_rs2),
        .BranchTaken       (BranchTaken),
        .PCWrite           (PCWrite),
        .IF_IDWrite        (IF_IDWrite),
        .IF_ID_Flush       (IF_ID_Flush),
        .ID_EX_Flush       (ID_EX_Flush)
    );

    Reg_id_ex u_id_ex (
        .clk                (clk),
        .reset_n            (reset_n),
        .flush              (ID_EX_Flush),

        .Branch_in          (id_Branch),
        .MemRead_in         (id_MemRead),
        .MemToReg_in        (id_MemToReg),
        .ALUOp_in           (id_ALUOp),
        .MemWrite_in        (id_MemWrite),
        .ALUSrc_in          (id_ALUSrc),
        .RegWrite_in        (id_RegWrite),

        .PC_in              (ifid_PC),
        .rData1_in          (id_rData1),
        .rData2_in          (id_rData2),
        .imm_in             (id_imm),
        .rs1_in             (id_rs1),
        .rs2_in             (id_rs2),
        .rd_in              (id_rd),
        .funct3_in          (id_funct3),
        .instr_30th_bit_in  (id_instr30),

        .Branch_out         (idex_Branch),
        .MemRead_out        (idex_MemRead),
        .MemToReg_out       (idex_MemToReg),
        .ALUOp_out          (idex_ALUOp),
        .MemWrite_out       (idex_MemWrite),
        .ALUSrc_out         (idex_ALUSrc),
        .RegWrite_out       (idex_RegWrite),

        .PC_out             (idex_PC),
        .rData1_out         (idex_rData1),
        .rData2_out         (idex_rData2),
        .imm_out            (idex_imm),
        .rs1_out            (idex_rs1),
        .rs2_out            (idex_rs2),
        .rd_out             (idex_rd),
        .funct3_out         (idex_funct3),
        .instr_30th_bit_out (idex_instr30)
    );

    wire        exmem_MemRead, exmem_MemToReg, exmem_MemWrite, exmem_RegWrite;
    wire [31:0] exmem_alu_out, exmem_write_data;
    wire [4:0]  exmem_rd;

    Forwarding_unit u_fwd (
        .EX_MEM_RegWrite   (exmem_RegWrite),
        .EX_MEM_RegisterRd  (exmem_rd),
        .MEM_WB_RegWrite   (memwb_RegWrite),
        .MEM_WB_RegisterRd (memwb_rd),
        .ID_EX_RegisterRs1 (idex_rs1),
        .ID_EX_RegisterRs2 (idex_rs2),
        .ForwardA          (ForwardA),
        .ForwardB          (ForwardB)
    );

    wire [31:0] alu_A;
    mux32_3 u_fwdA (
        .a   (idex_rData1),
        .b   (exmem_alu_out),
        .c   (wb_data),
        .sel (ForwardA),
        .out (alu_A)
    );

    wire [31:0] fwd_rData2;
    mux32_3 u_fwdB (
        .a   (idex_rData2),
        .b   (exmem_alu_out),
        .c   (wb_data),
        .sel (ForwardB),
        .out (fwd_rData2)
    );

    wire [31:0] alu_B;
    mux32 u_alusrc (
        .a   (fwd_rData2),
        .b   (idex_imm),
        .sel (idex_ALUSrc),
        .out (alu_B)
    );

    wire [3:0] ALU_opcode;
    ALU_control_unit u_alu_ctrl (
        .ALUOp          (idex_ALUOp),
        .funct3         (idex_funct3),
        .instr_30th_bit (idex_instr30),
        .ALU_opcode     (ALU_opcode)
    );

    alu u_alu (
        .A       (alu_A),
        .B       (alu_B),
        .opcode  (ALU_opcode),
        .alu_out (alu_out),
        .C       (alu_C),
        .N       (alu_N),
        .Z       (alu_Z),
        .V       (alu_V)
    );

    Reg_ex_mem u_ex_mem (
        .clk            (clk),
        .reset_n        (reset_n),

        .MemRead_in     (idex_MemRead),
        .MemToReg_in    (idex_MemToReg),
        .MemWrite_in    (idex_MemWrite),
        .RegWrite_in    (idex_RegWrite),

        .alu_out_in     (alu_out),
        .write_data_in  (fwd_rData2),
        .rd_in          (idex_rd),

        .MemRead_out    (exmem_MemRead),
        .MemToReg_out   (exmem_MemToReg),
        .MemWrite_out   (exmem_MemWrite),
        .RegWrite_out   (exmem_RegWrite),

        .alu_out_out    (exmem_alu_out),
        .write_data_out (exmem_write_data),
        .rd_out         (exmem_rd)
    );

    wire [31:0] mem_read_data;
    Data_memory u_dmem (
        .clk        (clk),
        .addr       (exmem_alu_out),
        .write_data (exmem_write_data),
        .mem_read   (exmem_MemRead),
        .mem_write  (exmem_MemWrite),
        .read_data  (mem_read_data)
    );

    wire        memwb_MemToReg;
    wire [31:0] memwb_read_data, memwb_alu_out;
    Reg_mem_wb u_mem_wb (
        .clk           (clk),
        .reset_n       (reset_n),

        .MemToReg_in   (exmem_MemToReg),
        .RegWrite_in   (exmem_RegWrite),
        .read_data_in  (mem_read_data),
        .alu_out_in    (exmem_alu_out),
        .rd_in         (exmem_rd),

        .MemToReg_out  (memwb_MemToReg),
        .RegWrite_out  (memwb_RegWrite),
        .read_data_out (memwb_read_data),
        .alu_out_out   (memwb_alu_out),
        .rd_out        (memwb_rd)
    );

    mux32 u_wb (
        .a   (memwb_alu_out),
        .b   (memwb_read_data),
        .sel (memwb_MemToReg),
        .out (wb_data)
    );

endmodule
