module PC_register(
    input      clk,
    input      reset_n,
    input      PCWrite,
    input      [31:0] next_PC,
    output reg [31:0] PC
);

    always @(posedge clk or negedge reset_n) begin
        if (reset_n == 1'b0) begin
            PC <= 32'h0; 
        end else if (PCWrite == 1'b1) begin
            PC <= next_PC; 
        end
    end

endmodule
