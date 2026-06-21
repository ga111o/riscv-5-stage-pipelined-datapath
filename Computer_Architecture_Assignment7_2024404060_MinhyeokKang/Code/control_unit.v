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

    localparam OP_R_TYPE = 7'b0110011;
    localparam OP_I_ARITH = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;

    always @(*) begin
        Branch   = 1'b0;
        MemRead  = 1'b0;
        MemToReg = 1'b0;
        ALUOp    = 2'b00;
        MemWrite = 1'b0;
        ALUSrc   = 1'b0;
        RegWrite = 1'b0;

        case (opcode)
            OP_R_TYPE: begin
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b10;
                MemWrite = 1'b0;
                ALUSrc   = 1'b0;
                RegWrite = 1'b1;
            end

            OP_I_ARITH: begin
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b11;
                MemWrite = 1'b0;
                ALUSrc   = 1'b1;
                RegWrite = 1'b1;
            end

            OP_LOAD: begin
               
                Branch   = 1'b0;
                MemRead  = 1'b1;
                MemToReg = 1'b1;
                ALUOp    = 2'b00;
                MemWrite = 1'b0;
                ALUSrc   = 1'b1;
                RegWrite = 1'b1;
            end

            OP_STORE: begin
               
                Branch   = 1'b0;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b00;
                MemWrite = 1'b1;
                ALUSrc   = 1'b1;
                RegWrite = 1'b0;
            end

            OP_BRANCH: begin
               
                Branch   = 1'b1;
                MemRead  = 1'b0;
                MemToReg = 1'b0;
                ALUOp    = 2'b01;
                MemWrite = 1'b0;
                ALUSrc   = 1'b0;
                RegWrite = 1'b0;
            end

            default: begin
               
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
