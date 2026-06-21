`timescale 1ns/1ps

module Instruction_memory(
    input  [31:0] PC,
    output [31:0] instruction
);

    reg [31:0] mem [0:255];

    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h0000_0000;
`ifdef HAZARD
        $readmemb("hazard_test.bin", mem);
`else
        $readmemb("sort.bin", mem);
`endif
    end

    // mem[PC[9:2]]: PC is a byte address; >>2 converts it to a word index.
    assign instruction = mem[PC[9:2]];

endmodule
