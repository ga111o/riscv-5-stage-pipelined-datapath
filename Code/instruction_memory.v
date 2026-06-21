`timescale 1ns/1ps

// Instruction memory (read-only, asynchronous).
//   PC -> instruction, fetching mem[PC[9:2]] (word-addressed: PC counts bytes,
//   each instruction is 4 bytes so the low 2 bits are dropped).
//
// The whole array is first cleared to 0 (opcode 0000000 -> Control_unit default
// = a harmless NOP/bubble) so that fetching past the end of a program never
// injects X's into the pipeline. The program is then loaded WITHOUT a hardcoded
// address range, so any size program (including the two unknown grading
// programs) is loaded correctly without editing this file.
//
// Compile with -DHAZARD to load hazard_test.bin instead of sort.bin.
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
