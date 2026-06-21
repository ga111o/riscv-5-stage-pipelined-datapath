`timescale 1ns/1ps

module ImmGen_unit(
    input      [31:0] instruction,
    output reg [31:0] imm
);

    // RISC-V opcode encodings used by the sorting program
    localparam OP_I_ARITH = 7'b0010011; // addi, ...
    localparam OP_LOAD    = 7'b0000011; // lw, ...
    localparam OP_STORE   = 7'b0100011; // sw, ...
    localparam OP_BRANCH  = 7'b1100011; // beq, bne, blt, bge

    wire [6:0] opcode = instruction[6:0];

    always @(*) begin
        case (opcode)
            // I-type: imm[11:0] = instruction[31:20]
            OP_I_ARITH,
            OP_LOAD: begin
                imm = {{20{instruction[31]}}, instruction[31:20]};
            end

            // S-type: imm[11:0] = {instruction[31:25], instruction[11:7]}
            OP_STORE: begin
                imm = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
            end

            // B-type: encoded halfword offset (imm[12:1]).
            // We deliberately do NOT shift left here; next_pc_logic.v performs
            // the 1-bit left shift when forming the branch target address.
            //   imm[12] = instruction[31]
            //   imm[11] = instruction[7]
            //   imm[10:5] = instruction[30:25]
            //   imm[4:1] = instruction[11:8]
            // So this module outputs the sign-extended 12-bit halfword offset
            // {imm[12], imm[11], imm[10:5], imm[4:1]}.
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
