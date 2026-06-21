`timescale 1ns/1ps

module alu (
    input  wire [31:0] A,
    input  wire [31:0] B,
    input  wire [3:0]  opcode,
    output reg  [31:0] alu_out,
    output reg         C,
    output reg         N,
    output reg         Z,
    output reg         V
);

    localparam OP_AND = 4'b0000;
    localparam OP_OR  = 4'b0001;
    localparam OP_ADD = 4'b0010;
    localparam OP_SUB = 4'b0110;
    localparam OP_SLT = 4'b0111;
    localparam OP_NOR = 4'b1100;

    wire [31:0] and_out = A & B;
    wire [31:0] or_out  = A | B;
    wire [31:0] nor_out = ~(A | B);
    wire [32:0] add_ext = {1'b0, A} + {1'b0, B};
    wire [32:0] sub_ext = {1'b0, A} + {1'b0, ~B} + 33'd1;
    wire [31:0] add_out = add_ext[31:0];
    wire [31:0] sub_out = sub_ext[31:0];

   
    wire [31:0] slt_out = ($signed(A) < $signed(B)) ? 32'h00000001 : 32'h00000000;
    always @(*) begin
        C = 1'b0;
        V = 1'b0;

        case (opcode)
            OP_AND: alu_out = and_out;
            OP_OR : alu_out = or_out;
            OP_ADD: begin
                alu_out = add_out;
                C = add_ext[32];
                V = (A[31] == B[31]) && (add_out[31] != A[31]);
            end
            OP_SUB: begin
                alu_out = sub_out;
                C = sub_ext[32];
                V = (A[31] != B[31]) && (sub_out[31] != A[31]);
            end
            OP_SLT: alu_out = slt_out;
            OP_NOR: alu_out = nor_out;
            default: alu_out = 32'h00000000;
        endcase

        N = alu_out[31];
        Z = (alu_out == 32'h00000000);
    end

endmodule
