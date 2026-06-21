`timescale 1ns/1ps

module ImmGen_unit(
    input      [31:0] instruction,
    output reg [31:0] imm
);

    localparam OP_I_ARITH = 7'b0010011;
    localparam OP_LOAD    = 7'b0000011;
    localparam OP_STORE   = 7'b0100011;
    localparam OP_BRANCH  = 7'b1100011;

    wire [6:0] opcode = instruction[6:0];

    always @(*) begin
        case (opcode)
            OP_I_ARITH,
            OP_LOAD: begin
                imm = {{20{instruction[31]}}, instruction[31:20]};
            end

            OP_STORE: begin
                imm = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
            end

            OP_BRANCH: begin
                imm = {{20{instruction[31]}},
                       instruction[31],
                       instruction[7],
                       instruction[30:25],
                       instruction[11:8]};
            end

            default: begin
                imm = 32'h0000_0000;
            end
        endcase
    end

endmodule
