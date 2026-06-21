`timescale 1ns/1ps

module ALU_control_unit(
    input  [1:0]      ALUOp,
    input  [2:0]      funct3,
    input             instr_30th_bit,
    output reg [3:0]  ALU_opcode
);

    // ALU opcodes (must match alu.v)
    localparam ALU_AND = 4'b0000;
    localparam ALU_OR  = 4'b0001;
    localparam ALU_ADD = 4'b0010;
    localparam ALU_SUB = 4'b0110;
    localparam ALU_SLT = 4'b0111;

    always @(*) begin
        case (ALUOp)
            2'b00: ALU_opcode = ALU_ADD;

            2'b01: begin
                case (funct3)
                    3'b000: ALU_opcode = ALU_SUB; // beq
                    3'b001: ALU_opcode = ALU_SUB; // bne
                    3'b100: ALU_opcode = ALU_SLT; // blt
                    3'b101: ALU_opcode = ALU_SLT; // bge
                    default: ALU_opcode = ALU_SUB;
                endcase
            end

            2'b10: begin
                case (funct3)
                    3'b000: ALU_opcode = (instr_30th_bit) ? ALU_SUB : ALU_ADD; // add / sub
                    3'b111: ALU_opcode = ALU_AND;                              // and
                    3'b110: ALU_opcode = ALU_OR;                               // or
                    default: ALU_opcode = ALU_ADD;
                endcase
            end

            2'b11: ALU_opcode = ALU_ADD;

            default: ALU_opcode = ALU_ADD;
        endcase
    end

endmodule
