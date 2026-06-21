module Instruction_memory(
    input  [31:0] PC,
    output [31:0] instruction
);

    reg [31:0] mem [0:255];

    initial begin
        $readmemb("sort.bin", mem, 0, 23);
    end

    // You must write the reason why mem[PC[9:2]] is used to fetch the instruction to your report.
    assign instruction = mem[PC[9:2]];

endmodule
