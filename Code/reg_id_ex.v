module Reg_id_ex(
    input         clk,
    input         reset_n,
    input         flush,

    input         Branch_in,
    input         MemRead_in,
    input         MemToReg_in,
    input  [1:0]  ALUOp_in,
    input         MemWrite_in,
    input         ALUSrc_in,
    input         RegWrite_in,

    input  [31:0] PC_in,
    input  [31:0] rData1_in,
    input  [31:0] rData2_in,
    input  [31:0] imm_in,
    input  [4:0]  rs1_in,
    input  [4:0]  rs2_in,
    input  [4:0]  rd_in,
    input  [2:0]  funct3_in,
    input         instr_30th_bit_in,

    output reg        Branch_out,
    output reg        MemRead_out,
    output reg        MemToReg_out,
    output reg [1:0]  ALUOp_out,
    output reg        MemWrite_out,
    output reg        ALUSrc_out,
    output reg        RegWrite_out,

    output reg [31:0] PC_out,
    output reg [31:0] rData1_out,
    output reg [31:0] rData2_out,
    output reg [31:0] imm_out,
    output reg [4:0]  rs1_out,
    output reg [4:0]  rs2_out,
    output reg [4:0]  rd_out,
    output reg [2:0]  funct3_out,
    output reg        instr_30th_bit_out
);

    // No write-enable: a load-use stall is implemented by flushing this
    // register (inserting a bubble) while Reg_if_id holds. A control-hazard
    // squash also flushes here.
    //   reset_n / flush -> clear ALL control signals AND data to 0 (a bubble:
    //   RegWrite/MemWrite/MemRead/Branch = 0 so it has no architectural effect).
    always @(posedge clk or negedge reset_n) begin
        if (reset_n == 1'b0 || flush == 1'b1) begin
            Branch_out         <= 1'b0;
            MemRead_out        <= 1'b0;
            MemToReg_out       <= 1'b0;
            ALUOp_out          <= 2'b00;
            MemWrite_out       <= 1'b0;
            ALUSrc_out         <= 1'b0;
            RegWrite_out       <= 1'b0;

            PC_out             <= 32'h0;
            rData1_out         <= 32'h0;
            rData2_out         <= 32'h0;
            imm_out            <= 32'h0;
            rs1_out            <= 5'h0;
            rs2_out            <= 5'h0;
            rd_out             <= 5'h0;
            funct3_out         <= 3'h0;
            instr_30th_bit_out <= 1'b0;
        end else begin
            Branch_out         <= Branch_in;
            MemRead_out        <= MemRead_in;
            MemToReg_out       <= MemToReg_in;
            ALUOp_out          <= ALUOp_in;
            MemWrite_out       <= MemWrite_in;
            ALUSrc_out         <= ALUSrc_in;
            RegWrite_out       <= RegWrite_in;

            PC_out             <= PC_in;
            rData1_out         <= rData1_in;
            rData2_out         <= rData2_in;
            imm_out            <= imm_in;
            rs1_out            <= rs1_in;
            rs2_out            <= rs2_in;
            rd_out             <= rd_in;
            funct3_out         <= funct3_in;
            instr_30th_bit_out <= instr_30th_bit_in;
        end
    end

endmodule
