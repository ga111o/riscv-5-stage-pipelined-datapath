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

    always @(*) begin
        if (EX_MEM_RegWrite && (EX_MEM_RegisterRd != 5'd0) &&
            (EX_MEM_RegisterRd == ID_EX_RegisterRs1)) begin
            ForwardA = 2'b10;
        end else if (MEM_WB_RegWrite && (MEM_WB_RegisterRd != 5'd0) &&
                     (MEM_WB_RegisterRd == ID_EX_RegisterRs1)) begin
            ForwardA = 2'b01;
        end else begin
            ForwardA = 2'b00;
        end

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
