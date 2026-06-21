module next_pc_logic(
    input [31:0]  if_PC,
    input [31:0]  ex_PC,
    input [31:0]  imm,
    input         Branch,
    input [2:0]   funct3,
    input         Z,
    input [31:0]  alu_out,
    output reg [31:0] next_PC,
    output reg        BranchTaken
);

    wire [31:0] if_pc_plus_4;
    wire [31:0] branch_target_PC;

    assign if_pc_plus_4    = if_PC + 32'd4;
    assign branch_target_PC = ex_PC + (imm << 1);

    always @(*) begin
        BranchTaken = 1'b0;
        next_PC = if_pc_plus_4;

        if (Branch) begin
            case (funct3)
                3'b000: begin // beq
                    if (Z) begin
                        BranchTaken = 1'b1;
                        next_PC = branch_target_PC;
                    end
                end
                3'b001: begin // bne
                    if (!Z) begin
                        BranchTaken = 1'b1;
                        next_PC = branch_target_PC;
                    end
                end
                3'b100: begin // blt
                    if (alu_out[0] == 1'b1) begin
                        BranchTaken = 1'b1;
                        next_PC = branch_target_PC;
                    end
                end 
                3'b101: begin // bge 
                    if (alu_out[0] == 1'b0) begin
                        BranchTaken = 1'b1;
                        next_PC = branch_target_PC;
                    end
                end 
                default: begin BranchTaken = 1'b0; end 
            endcase
        end
    end

endmodule
