module Reg_if_id(
    input         clk,
    input         reset_n,
    input         IF_IDWrite,
    input         flush,
    input  [31:0] PC_in,
    input  [31:0] instruction_in,
    output reg [31:0] PC_out,
    output reg [31:0] instruction_out
);

    always @(posedge clk or negedge reset_n) begin
        if (reset_n == 1'b0) begin
            PC_out          <= 32'h0;
            instruction_out <= 32'h0;
        end else if (flush == 1'b1) begin
            PC_out          <= 32'h0;
            instruction_out <= 32'h0;
        end else if (IF_IDWrite == 1'b1) begin
            PC_out          <= PC_in;
            instruction_out <= instruction_in;
        end
    end

endmodule
