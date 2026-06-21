module Reg_mem_wb(
    input         clk,
    input         reset_n,

    input         MemToReg_in,
    input         RegWrite_in,
    input  [31:0] read_data_in,
    input  [31:0] alu_out_in,
    input  [4:0]  rd_in,

    output reg        MemToReg_out,
    output reg        RegWrite_out,
    output reg [31:0] read_data_out,
    output reg [31:0] alu_out_out,
    output reg [4:0]  rd_out
);

    // Plain latch: no flush and no stall (same reasoning as EX/MEM). Clears on
    // reset, latches its inputs every other cycle.
    always @(posedge clk or negedge reset_n) begin
        if (reset_n == 1'b0) begin
            MemToReg_out  <= 1'b0;
            RegWrite_out  <= 1'b0;
            read_data_out <= 32'h0;
            alu_out_out   <= 32'h0;
            rd_out        <= 5'h0;
        end else begin
            MemToReg_out  <= MemToReg_in;
            RegWrite_out  <= RegWrite_in;
            read_data_out <= read_data_in;
            alu_out_out   <= alu_out_in;
            rd_out        <= rd_in;
        end
    end

endmodule
