`timescale 1ns/1ps

// 2-to-1 32-bit multiplexer.
//   out = (sel == 1'b0) ? a : b
module mux_32_2to1 (
    input  [31:0] a,
    input  [31:0] b,
    input         sel,
    output [31:0] out
);

    assign out = sel ? b : a;

endmodule
