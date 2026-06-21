module Rf(
    input         clk,
    input         we,
    input  [4:0]  wReg,
    input  [4:0]  rReg1,
    input  [4:0]  rReg2,
    input  [31:0] wData,

    output [31:0] rData1,
    output [31:0] rData2
);

    reg [31:0] regs [0:31];

    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            regs[i] = 32'h0000_0000;
        end
    end

    // Pipeline design uses write on the falling edge so that
    // values written back in WB can be read by the next ID stage
    // within the same clock cycle.
    always @(negedge clk) begin
        if (we == 1'b1) begin
            if (wReg != 5'd0) begin
                regs[wReg] <= wData;
            end
        end
    end

    // Asynchronous read
    assign rData1 = (rReg1 == 5'd0) ? 32'h0000_0000 : regs[rReg1];
    assign rData2 = (rReg2 == 5'd0) ? 32'h0000_0000 : regs[rReg2];

endmodule
