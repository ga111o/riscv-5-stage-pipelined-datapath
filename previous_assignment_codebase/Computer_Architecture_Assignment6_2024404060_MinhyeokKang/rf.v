`timescale 1ns/1ps

// 32 x 32비트 레지스터 파일
// - 두 개의 비동기(조합) 읽기 포트와 한 개의 동기식 쓰기 포트를 제공한다.
// - RISC-V GPR과 동일하게 x0(레지스터 0)은 0으로 하드와이어드되어,
//   x0에 대한 쓰기는 무시되고 x0 읽기는 항상 0을 반환한다.
module rf (
    input  wire        clk,     // 클럭 신호
    input  wire        we,      // 쓰기 활성화 (active high)
    input  wire [4:0]  wReg,    // 쓰기 레지스터 주소
    input  wire [4:0]  rReg1,   // 읽기 레지스터 주소 1 (rs1)
    input  wire [4:0]  rReg2,   // 읽기 레지스터 주소 2 (rs2)
    input  wire [31:0] wData,   // 쓰기 데이터
    output wire [31:0] rData1,  // 읽기 데이터 1 (rs1)
    output wire [31:0] rData2   // 읽기 데이터 2 (rs2)
);

    // 32개의 32비트 레지스터로 구성된 레지스터 배열
    reg [31:0] regs [0:31];

    // 시뮬레이션 시작 시 모든 레지스터를 0으로 초기화한다.
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'h00000000;
    end

    // 동기식 쓰기: clk 상승 에지에서 we=1이면 wReg가 가리키는 레지스터에 wData를 저장한다.
    // 단, x0(wReg==0)에 대한 쓰기는 하드와이어링을 위해 무시한다.
    always @(posedge clk) begin
        if (we && (wReg != 5'd0))
            regs[wReg] <= wData;
    end

    // 비동기(조합) 읽기: 읽기 주소가 바뀌면 클럭과 무관하게 즉시 갱신된다.
    // x0를 읽으면 항상 0을 출력한다.
    assign rData1 = (rReg1 == 5'd0) ? 32'h00000000 : regs[rReg1];
    assign rData2 = (rReg2 == 5'd0) ? 32'h00000000 : regs[rReg2];

endmodule
