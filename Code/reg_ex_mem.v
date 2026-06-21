module Reg_ex_mem(
    input         clk,
    input         reset_n,

    input         MemRead_in,
    input         MemToReg_in,
    input         MemWrite_in,
    input         RegWrite_in,

    input  [31:0] alu_out_in,
    input  [31:0] write_data_in,
    input  [4:0]  rd_in,

    output reg        MemRead_out,
    output reg        MemToReg_out,
    output reg        MemWrite_out,
    output reg        RegWrite_out,

    output reg [31:0] alu_out_out,
    output reg [31:0] write_data_out,
    output reg [4:0]  rd_out
);

    // Plain latch: no flush and no stall are needed here. Once an instruction
    // reaches EX it is on the correct path (branches are already resolved by
    // EX) and it never needs to be held, so this register only clears on reset
    // and latches its inputs every cycle otherwise.
    always @(posedge clk or negedge reset_n) begin
        if (reset_n == 1'b0) begin
            MemRead_out    <= 1'b0;
            MemToReg_out   <= 1'b0;
            MemWrite_out   <= 1'b0;
            RegWrite_out   <= 1'b0;
            alu_out_out    <= 32'h0;
            write_data_out <= 32'h0;
            rd_out         <= 5'h0;
        end else begin
            MemRead_out    <= MemRead_in;
            MemToReg_out   <= MemToReg_in;
            MemWrite_out   <= MemWrite_in;
            RegWrite_out   <= RegWrite_in;
            alu_out_out    <= alu_out_in;
            write_data_out <= write_data_in;
            rd_out         <= rd_in;
        end
    end

endmodule
