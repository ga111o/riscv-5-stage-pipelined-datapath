module Data_memory(
    input         clk,
    input  [31:0] addr,
    input  [31:0] write_data,
    input         mem_read,
    input         mem_write,
    output [31:0] read_data
);

    reg [31:0] mem [0:255];

    initial begin
        $readmemh("data.hex", mem, 0, 4);
    end
    
    // Memory write logic
    always @(posedge clk) begin
        if (mem_write == 1'b1) begin
            mem[addr[9:2]] <= write_data;
        end
    end

    // Memory output logic
    assign read_data = (mem_read == 1'b1) ? mem[addr[9:2]] : 32'h0000_0000;
    
endmodule
