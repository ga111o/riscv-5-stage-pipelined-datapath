`timescale 1ns/1ps

module Control_unit(
    input  [6:0] opcode,

    output reg       Branch,
    output reg       MemRead,
    output reg       MemToReg,
    output reg [1:0] ALUOp,
    output reg       MemWrite,
    output reg       ALUSrc,
    output reg       RegWrite
);

    // RISC-V opcode encodings used by the sorting program
    localparam OP_R_TYPE = 7'b0110011; // R-type arithmetic (e.g. add, sub, and, or)
    localparam OP_I_ARITH = 7'b0010011; // I-type arithmetic (e.g. addi)
    localparam OP_LOAD   = 7'b0000011; // lw
    localparam OP_STORE  = 7'b0100011; // sw
    localparam OP_BRANCH = 7'b1100011; // beq, bne, blt, bge

    always @(*) begin
        // Default: NOP-like (all control signals deasserted)
        Branch   = 1'b0;
        MemRead  = 1'b0;
        MemToReg = 1'b0;
        ALUOp    = 2'b00;
        MemWrite = 1'b0;
        ALUSrc   = 1'b0;
        RegWrite = 1'b0;

        case (opcode)
            OP_R_TYPE: begin
                // ALU uses two register operands, write result back to rd
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b10; // funct3/funct7 decide ALU op
                MemWrite = 1'b0;
                ALUSrc   = 1'b0;
                RegWrite = 1'b1;
            end

            OP_I_ARITH: begin
                // addi: ALU adds rs1 + imm, write result back to rd
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b11; // dedicated category for I-type ADD (no funct7)
                MemWrite = 1'b0;
                ALUSrc   = 1'b1;
                RegWrite = 1'b1;
            end

            OP_LOAD: begin
                // lw: ALU computes rs1 + imm as address, then read memory
                Branch   = 1'b0;
                MemRead  = 1'b1;
                MemToReg = 1'b1;
                ALUOp    = 2'b00; // ADD for address calculation
                MemWrite = 1'b0;
                ALUSrc   = 1'b1;
                RegWrite = 1'b1;
            end

            OP_STORE: begin
                // sw: ALU computes rs1 + imm as address, then write memory
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0; // don't care, no register write
                ALUOp    = 2'b00; // ADD for address calculation
                MemWrite = 1'b1;
                ALUSrc   = 1'b1;
                RegWrite = 1'b0;
            end

            OP_BRANCH: begin
                // beq/bne/blt/bge: ALU compares rs1 vs rs2 (no immediate path)
                Branch   = 1'b1;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b01; // SUB / SLT depending on funct3
                MemWrite = 1'b0;
                ALUSrc   = 1'b0;
                RegWrite = 1'b0;
            end

            default: begin
                // Unsupported opcode: keep defaults (everything deasserted)
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b00;
                MemWrite = 1'b0;
                ALUSrc   = 1'b0;
                RegWrite = 1'b0;
            end
        endcase
    end

endmodule
