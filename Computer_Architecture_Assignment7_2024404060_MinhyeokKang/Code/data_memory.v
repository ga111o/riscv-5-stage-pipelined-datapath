`timescale 1ns/1ps

module Data_memory(
    input         clk,
    input  [31:0] addr,
    input  [31:0] write_data,
    input         mem_read,
    input         mem_write,
    output [31:0] read_data
);

    reg [31:0] mem [0:255];

    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h0000_0000;
`ifdef HAZARD
        $readmemh("hazard_data.hex", mem);
`else
        $readmemh("data.hex", mem);
`endif
    end

    always @(posedge clk) begin
        if (mem_write == 1'b1) begin
            mem[addr[9:2]] <= write_data;
        end
    end

    assign read_data = (mem_read == 1'b1) ? mem[addr[9:2]] : 32'h0000_0000;

endmodule
