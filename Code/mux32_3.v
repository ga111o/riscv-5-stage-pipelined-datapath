`timescale 1ns/1ps

// 3-to-1 32-bit multiplexer for the forwarding paths.
// Select encoding matches the forwarding-unit table:
//   2'b00 -> a : ID/EX register data (no forwarding)
//   2'b10 -> b : EX/MEM alu_out      (EX hazard, most recent)
//   2'b01 -> c : MEM/WB write-back   (MEM hazard)
module mux32_3 (
    input  [31:0] a,
    input  [31:0] b,
    input  [31:0] c,
    input  [1:0]  sel,
    output reg [31:0] out
);

    always @(*) begin
        case (sel)
            2'b00:   out = a;
            2'b10:   out = b;
            2'b01:   out = c;
            default: out = a;
        endcase
    end

endmodule
