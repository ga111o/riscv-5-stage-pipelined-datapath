module Next_pc_logic(
    input [31:0]  PC,
    input [31:0]  imm,
    input         Branch,
    input [2:0]   funct3,
    input         Z,
    input [31:0]  alu_out,
    output reg [31:0] next_PC
);

    wire [31:0] PC_plus_4;
    wire [31:0] branch_target;

    assign PC_plus_4 = PC + 32'd4;
    assign branch_target = PC + (imm << 1);

    always @(*) begin
        if (Branch) begin
            case (funct3)
                3'b000: begin next_PC = (Z) ? branch_target : PC_plus_4; end // beq
                3'b001: begin next_PC = (!Z) ? branch_target : PC_plus_4; end // bne
                3'b100: begin // blt
                    if (alu_out[0] == 1'b1) begin next_PC = branch_target; end 
                    else begin next_PC = PC_plus_4; end
                    end 
                3'b101: begin // bge 
                    if (alu_out[0] == 1'b0) begin next_PC = branch_target; end
                    else begin next_PC = PC_plus_4; end
                 end 
                default: begin next_PC = PC_plus_4; end 
            endcase
        end else begin
            next_PC = PC_plus_4; // Default to PC + 4 for non-branch instructions
        end
    end

endmodule
