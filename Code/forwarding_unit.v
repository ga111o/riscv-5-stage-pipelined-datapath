module Forwarding_unit(
    input        EX_MEM_RegWrite,
    input  [4:0] EX_MEM_RegisterRd,
    input        MEM_WB_RegWrite,
    input  [4:0] MEM_WB_RegisterRd,
    input  [4:0] ID_EX_RegisterRs1,
    input  [4:0] ID_EX_RegisterRs2,
    output reg [1:0] ForwardA,
    output reg [1:0] ForwardB
);

    // Combinational forwarding (textbook). For each EX source operand:
    //   EX hazard  -> 2'b10 : the instruction in EX/MEM writes the register this
    //                 operand reads (most recent producer, highest priority).
    //   MEM hazard -> 2'b01 : the instruction in MEM/WB writes it, AND the EX
    //                 hazard did not already cover it.
    //   otherwise  -> 2'b00 : read the value latched in ID/EX.
    // The x0 (RegisterRd != 0) guard prevents forwarding a write to x0.
    always @(*) begin
        // ---- ForwardA (operand Rs1) ----
        if (EX_MEM_RegWrite && (EX_MEM_RegisterRd != 5'd0) &&
            (EX_MEM_RegisterRd == ID_EX_RegisterRs1)) begin
            ForwardA = 2'b10;
        end else if (MEM_WB_RegWrite && (MEM_WB_RegisterRd != 5'd0) &&
                     (MEM_WB_RegisterRd == ID_EX_RegisterRs1)) begin
            ForwardA = 2'b01;
        end else begin
            ForwardA = 2'b00;
        end

        // ---- ForwardB (operand Rs2) ----
        if (EX_MEM_RegWrite && (EX_MEM_RegisterRd != 5'd0) &&
            (EX_MEM_RegisterRd == ID_EX_RegisterRs2)) begin
            ForwardB = 2'b10;
        end else if (MEM_WB_RegWrite && (MEM_WB_RegisterRd != 5'd0) &&
                     (MEM_WB_RegisterRd == ID_EX_RegisterRs2)) begin
            ForwardB = 2'b01;
        end else begin
            ForwardB = 2'b00;
        end
    end

endmodule
