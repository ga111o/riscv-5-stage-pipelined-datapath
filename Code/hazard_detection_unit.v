module Hazard_detection_unit(
    input        ID_EX_MemRead,
    input  [4:0] ID_EX_RegisterRd,
    input  [4:0] IF_ID_RegisterRs1,
    input  [4:0] IF_ID_RegisterRs2,
    input        BranchTaken,
    output       PCWrite,
    output       IF_IDWrite,
    output       IF_ID_Flush,
    output       ID_EX_Flush
);

    reg pcwrite_r, if_idwrite_r, if_id_flush_r, id_ex_flush_r;

    assign PCWrite     = pcwrite_r;
    assign IF_IDWrite  = if_idwrite_r;
    assign IF_ID_Flush = if_id_flush_r;
    assign ID_EX_Flush = id_ex_flush_r;

    always @(*) begin
        // Default: no hazard -> let everything advance.
        pcwrite_r     = 1'b1;
        if_idwrite_r  = 1'b1;
        if_id_flush_r = 1'b0;
        id_ex_flush_r = 1'b0;

        // ---- Load-use data hazard ----
        // The instruction in EX is a load and the instruction in ID reads its
        // destination. Forwarding cannot fix this (the value isn't read from
        // memory until MEM), so stall one cycle: freeze PC and IF/ID, and turn
        // the ID/EX register into a bubble.
        if (ID_EX_MemRead &&
            ((ID_EX_RegisterRd == IF_ID_RegisterRs1) ||
             (ID_EX_RegisterRd == IF_ID_RegisterRs2))) begin
            pcwrite_r     = 1'b0; // hold PC
            if_idwrite_r  = 1'b0; // hold IF/ID (keep the dependent instr in ID)
            id_ex_flush_r = 1'b1; // insert bubble into EX
        end

        // ---- Control hazard ----
        // A taken branch (resolved in EX) means the two instructions fetched
        // after it (now in ID and IF) are on the wrong path: flush both ID/EX
        // and IF/ID. PC is redirected to the branch target by next_pc_logic.
        if (BranchTaken) begin
            if_id_flush_r = 1'b1;
            id_ex_flush_r = 1'b1;
            pcwrite_r     = 1'b1; // ensure PC takes the branch target
            if_idwrite_r  = 1'b1;
        end
    end

endmodule
