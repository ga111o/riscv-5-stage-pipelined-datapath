# 5-Stage Pipelined Datapath 설계 보고서

**과목:** Computer Architecture — Assignment 7
**학번 / 이름:** 2024404060 / Minhyeok Kang
**제출일:** 2026-06-17

---

## 1. 문제 정의 (Problem Statement)

이전 과제에서 구현한 단일 사이클(single-cycle) RISC-V 데이터패스를 **IF / ID / EX / MEM / WB** 의 5단계 파이프라인 데이터패스로 확장하는 것이 본 과제의 목표이다. 단일 사이클 구조는 한 명령어가 한 클럭 안에 모든 단계를 거치므로 클럭 주기가 가장 느린 경로(critical path)에 묶여 성능이 낮다. 파이프라이닝은 각 단계를 레지스터로 분리하여 여러 명령어를 동시에 처리(throughput 향상)하지만, 그 대가로 **파이프라인 해저드(hazard)** 가 발생한다.

본 과제에서는 다음 세 가지 해저드를 모두 처리해야 한다.

1. **데이터 해저드(Data hazard):** 앞선 명령어가 아직 레지스터 파일에 기록하지 않은 값을 뒤따르는 명령어가 읽으려 할 때 발생.
2. **load-use 해저드:** `lw` 가 적재한 값을 바로 다음 명령어가 사용할 때 발생하는 특수한 데이터 해저드. 포워딩만으로는 해결되지 않는다.
3. **제어 해저드(Control hazard):** 분기(branch)의 성립 여부가 확정되기 전에 잘못된 경로의 명령어가 이미 인출(fetch)되어 버리는 경우.

이를 위해 단계 사이에 **파이프라인 레지스터** 4종을 추가하고, **포워딩 유닛(forwarding unit)** 과 **해저드 검출 유닛(hazard detection unit)** 을 구현한다. 지원해야 하는 명령어 집합은 `add, addi, lw, sw, beq, blt, bge` 이다. 최종 검증은 (1) 정렬 프로그램 `sort.bin` 의 결과가 단일 사이클 결과와 동일한지, (2) 해저드 집중 테스트 프로그램 `hazard_test.bin` 의 각 해저드가 올바르게 처리되는지로 수행한다.

---

## 2. 설계 명세 (Design Specification)

### 2.1 전체 구조

데이터패스는 5단계로 구성되며, 인접한 두 단계 사이에 파이프라인 레지스터를 둔다.

```
        IF              ID                EX               MEM             WB
  ┌───────────┐  ┌──────────────┐  ┌───────────┐   ┌────────────┐  ┌──────────┐
  │ PC + IMEM │->│ Decode + RF  │->│ ALU + FWD │-> │ Data memory │->│ WB mux   │
  └───────────┘  └──────────────┘  └───────────┘   └────────────┘  └──────────┘
        │   IF/ID │          ID/EX │       EX/MEM │          MEM/WB │
        └─reg─────┘──────────reg───┘────────reg───┘───────────reg───┘
```

- **IF:** `PC_register` → `Instruction_memory` → `Reg_if_id`. 다음 PC는 `next_pc_logic` 이 계산한다.
- **ID:** `Reg_if_id` 의 명령어를 디코딩하여 `Control_unit`, `ImmGen_unit`, `Rf`(레지스터 파일)에 공급하고, `Hazard_detection_unit` 을 구동한 뒤 `Reg_id_ex` 에 래치한다.
- **EX:** `Forwarding_unit` 과 두 개의 3:1 포워딩 먹스(`mux32_3`), `ALUSrc` 먹스(`mux32`), `ALU_control_unit`, `alu` 로 연산을 수행하고 `Reg_ex_mem` 에 래치한다. **분기는 이 EX 단계에서 해소된다.**
- **MEM:** `Data_memory` 접근 후 `Reg_mem_wb` 에 래치한다.
- **WB:** `MemToReg` 먹스(`mux32`)로 기록할 값을 선택하여 레지스터 파일의 쓰기 포트로 되돌린다.

### 2.2 모듈 목록 및 역할

| 파일 | 역할 | 구분 |
| --- | --- | --- |
| `pipeline_datapath.v` | 최상위 모듈, 5단계 결선 | 직접 구현 |
| `pc_register.v` | PC 저장/갱신 (`PCWrite=0` 시 hold) | 제공(완성) |
| `next_pc_logic.v` | 순차 PC / 분기 타깃 선택, `BranchTaken` 생성 | 제공(완성) |
| `rf.v` | 레지스터 파일 (negedge 기록, async 읽기) | 제공(완성) |
| `instruction_memory.v` | 명령어 메모리 | 재사용 |
| `control_unit.v` | opcode → 제어신호 | 재사용 |
| `immgen_unit.v` | 즉치값(immediate) 생성 | 재사용 |
| `alu_control_unit.v` | ALUOp/funct3 → ALU 연산코드 | 재사용 |
| `alu.v` | 산술/논리 연산 | 재사용 |
| `data_memory.v` | 데이터 메모리 | 재사용 |
| `mux32.v` | 2:1 32-bit 먹스 | 직접 구현 |
| `mux32_3.v` | 3:1 32-bit 먹스 (포워딩용) | 직접 구현 |
| `reg_if_id.v` | IF/ID 파이프라인 레지스터 | 스켈레톤 완성 |
| `reg_id_ex.v` | ID/EX 파이프라인 레지스터 | 스켈레톤 완성 |
| `reg_ex_mem.v` | EX/MEM 파이프라인 레지스터 | 스켈레톤 완성 |
| `reg_mem_wb.v` | MEM/WB 파이프라인 레지스터 | 스켈레톤 완성 |
| `hazard_detection_unit.v` | load-use stall + 분기 flush 생성 | 스켈레톤 완성 |
| `forwarding_unit.v` | EX/MEM·MEM/WB 포워딩 신호 생성 | 스켈레톤 완성 |
| `tb_pipeline_datapath.v` | 테스트벤치 | 직접 구현 |

### 2.3 제어 신호와 인터페이스

모든 모듈의 입출력 포트는 과제 명세 Table 2와 일치하도록 구현하였다. 특이 사항은 다음과 같다.

- **`PC_register` 의 `PCWrite` 포트:** load-use stall 시 해저드 유닛이 `PCWrite=0` 을 구동하여 PC를 직접 hold 한다. 외부 PC-hold 먹스가 필요 없다.
- **`next_pc_logic` 의 `if_PC` / `ex_PC` 분리와 `BranchTaken` 출력:** 순차 PC는 `if_PC + 4`(IF 단계 PC), 분기 타깃은 `ex_PC + (imm<<1)`(EX 단계 PC)로 계산한다. 즉 **분기는 EX에서 해소**되며, 모듈이 `BranchTaken` 을 직접 출력하므로 별도 합성 로직이 필요 없다.
- **`rf.v` 는 `negedge clk` 에 기록:** WB가 기록한 값이 같은 사이클 후반부의 ID 읽기에 곧바로 보이므로, 3-칸 떨어진 WB→ID RAW 해저드가 레지스터 파일 자체에서 해소된다(추가 bypass 먹스 불필요).
- **`Data_memory` 는 Table 2가 생략한 `clk`, `mem_read` 포트를 추가로 가진다.** 동기 쓰기와 게이팅된 읽기를 위해 기능상 필요하다.

### 2.4 포워딩 인코딩 (과제 Table 3 준수)

| 신호 값 | 소스 | 의미 |
| --- | --- | --- |
| `Forward{A,B}=2'b00` | ID/EX 레지스터 | 포워딩 없음 (레지스터 파일 값 사용) |
| `Forward{A,B}=2'b10` | EX/MEM 레지스터 | 직전 ALU 결과 포워딩 (EX hazard) |
| `Forward{A,B}=2'b01` | MEM/WB 레지스터 | 그 이전 결과/메모리 읽기 포워딩 (MEM hazard) |

`mux32_3` 의 select 인코딩(`00→a`, `10→b`, `01→c`)을 이 표에 정확히 매핑하였다.

---

## 3. 구현 (Your Implementation, 20%)

### 3.1 처리 가능한 해저드와 담당 유닛

본 데이터패스는 세 가지 해저드를 모두 처리한다.

#### (1) 데이터 해저드 — `Forwarding_unit` 담당

EX 단계의 ALU 피연산자가 아직 레지스터 파일에 기록되지 않은 이전 명령어의 결과를 필요로 할 때, 결과를 파이프라인 레지스터에서 직접 ALU 입력으로 **포워딩(bypass)** 하여 해소한다. `Forwarding_unit` 은 조합 논리로 다음을 판정한다(Rs1→ForwardA, Rs2→ForwardB 동일 논리).

```verilog
// EX hazard (최우선): 직전 명령어(EX/MEM)가 이 피연산자를 기록
if (EX_MEM_RegWrite && (EX_MEM_RegisterRd != 0) &&
    (EX_MEM_RegisterRd == ID_EX_RegisterRs))      Forward = 2'b10;
// MEM hazard: 두 칸 앞 명령어(MEM/WB)가 기록 (EX hazard로 처리 안 된 경우만)
else if (MEM_WB_RegWrite && (MEM_WB_RegisterRd != 0) &&
         (MEM_WB_RegisterRd == ID_EX_RegisterRs))  Forward = 2'b01;
else                                               Forward = 2'b00;
```

- **EX hazard 우선순위:** 같은 레지스터를 EX/MEM과 MEM/WB가 모두 기록하는 경우, 더 최근 값인 EX/MEM(`2'b10`)을 선택해야 한다. `if-else` 구조로 EX 조건을 먼저 검사하여 보장한다.
- **`RegisterRd != 0` 가드:** `x0` 은 항상 0이므로, `x0` 에 대한 (무의미한) 쓰기를 포워딩하지 않는다.
- 포워딩된 피연산자는 ALU의 두 입력(A, B)뿐 아니라 **분기 비교**와 **store 데이터** 에도 사용된다. `pipeline_datapath.v` 에서 `mux32_3` 출력이 ALU 입력으로, ForwardB 출력(`fwd_rData2`)이 `Reg_ex_mem` 의 `write_data_in` 으로 연결된다.

#### (2) load-use 해저드 — `Hazard_detection_unit` 의 1-cycle stall + 포워딩

`lw` 결과는 MEM 단계가 끝나야 확정되므로, 바로 다음 명령어가 EX에 진입하는 시점에는 아직 값이 없다(아래 §3.2 참조). `Hazard_detection_unit` 이 이를 검출하여 한 사이클 stall한다.

```verilog
if (ID_EX_MemRead &&
    ((ID_EX_RegisterRd == IF_ID_RegisterRs1) ||
     (ID_EX_RegisterRd == IF_ID_RegisterRs2))) begin
    PCWrite = 0; IF_IDWrite = 0;   // PC와 IF/ID를 freeze (의존 명령을 ID에 1사이클 더 잡아둠)
    ID_EX_Flush = 1;               // ID/EX를 bubble로 (EX에 거품 삽입)
end
```

한 사이클 stall 후에는 `lw` 가 MEM/WB에 도달하므로, 이후 적재값이 **MEM/WB 포워딩(`2'b01`)** 으로 의존 명령어에 공급된다. 즉 stall과 포워딩이 함께 동작한다.

#### (3) 제어 해저드 — `Hazard_detection_unit` 의 flush (EX 해소)

분기는 EX 단계에서 해소되며, `next_pc_logic` 이 `BranchTaken` 을 출력한다. 분기가 성립(taken)하면, 분기 뒤에 이미 잘못 인출된 두 명령어(IF/ID, ID/EX에 위치)를 무효화한다.

```verilog
if (BranchTaken) begin
    IF_ID_Flush = 1;   // ID 단계의 잘못된 명령어 squash
    ID_EX_Flush = 1;   // EX로 진입하려는 잘못된 명령어 squash (bubble)
end
```

PC는 `next_pc_logic` 이 계산한 분기 타깃으로 재설정된다.

### 3.2 포워딩이 있어도 load-use 해저드에 stall이 필요한 이유

포워딩은 **생산자의 결과가 이미 계산되어 있을 때만** 동작한다. 일반 R-type/`addi` 의 결과는 **EX 단계 끝**에 ALU에서 확정되므로, 바로 다음 명령어가 EX에 들어오는 시점에 EX/MEM 레지스터에서 포워딩할 수 있다(거품 없이 해결).

그러나 `lw` 의 적재값은 **MEM 단계 끝**(데이터 메모리 읽기 완료)에야 확정된다. 다음 그림에서 보듯, `lw` 바로 뒤 명령어가 EX에 진입하는 사이클에는 `lw` 가 아직 MEM 단계에 있어 값이 존재하지 않는다.

```
        cyc1   cyc2   cyc3   cyc4   cyc5
 lw     IF     ID     EX     MEM    WB
 add           IF     ID     EX*    MEM     <- add의 EX(cyc4)에서 x9 필요
                            └ lw의 MEM 결과는 cyc4 '끝'에 나옴 → 너무 늦음
```

시간을 거슬러 데이터를 보낼 수는 없으므로(데이터가 아직 없음), **반드시 한 사이클 stall** 하여 `add` 의 EX를 한 칸 늦춘다. 그러면 `lw` 가 MEM/WB에 있는 사이클에 `add` 가 EX에 오게 되어, MEM/WB 포워딩으로 값을 공급할 수 있다. 즉 load-use는 "포워딩 1개로는 부족하고, 1 stall + 포워딩"이 필요하다.

실측: `hazard_test.bin` 의 `lw x9` → `add x11,x9,x1` 쌍에서 `t=125000` 에 stall(`PCWrite=0, IF_IDWrite=0, ID_EX_Flush=1`)이 발생하고, `t=145000` 에 `FwdA=01`(MEM/WB)로 `x9` 가 공급되어 `x11=9+5=14` 가 정확히 계산되었다(§4.2 참조).

### 3.3 IF/ID·ID/EX 에는 flush가 필요하고 EX/MEM·MEM/WB 에는 불필요한 이유

flush의 목적은 **잘못된 경로(wrong-path)로 인출된 명령어를 무효화**하거나 **load-use 거품을 삽입**하는 것이다. 본 설계에서 분기는 EX에서 해소되므로, 분기가 taken일 때 무효화해야 할 잘못된 명령어는 분기 **뒤쪽**, 즉 아직 IF/ID(ID 단계)와 ID/EX(EX 진입 직전)에 있는 두 명령어뿐이다.

- **IF/ID flush:** ID 단계에 있는 잘못된 명령어를 NOP으로 만든다.
- **ID/EX flush:** EX로 진입하려는 잘못된 명령어(또는 load-use 거품)를 모든 제어신호 0으로 클리어한다.

반면 **EX/MEM, MEM/WB 에 도달한 명령어는 이미 분기 해소 지점(EX)을 통과한, 확정된 정상 경로의 명령어** 이다. 분기보다 앞선(older) 명령어이거나 분기 자신이므로 결코 squash 대상이 아니다. 또한 이 두 레지스터는 stall 대상도 아니다 — 일단 EX를 지난 명령어는 멈출 이유가 없다. 따라서 두 레지스터는 reset에만 클리어되는 순수 래치로 구현했고, flush/stall 포트를 두지 않았다. (불필요한 flush 포트를 추가하면 정상 명령어를 잘못 무효화할 위험만 생긴다.)

### 3.4 분기를 ID 단계에서 해소한다면 두 flush가 모두 필요한가?

**아니다. flush 한 개(IF/ID)만 필요하다.**

분기를 ID에서 해소하면, 분기가 ID에 있을 때 그 뒤에 인출된 잘못된 명령어는 **단 하나(IF 단계, 다음 사이클에 IF/ID로 들어옴)** 뿐이다. 분기 판정이 한 단계 빨라지므로 잘못된 경로 명령어의 수가 2개 → 1개로 줄어든다. 따라서:

- **IF/ID flush 만 필요** (또는 IF에서 fetch되는 즉시 무효화). `ID_EX_Flush`(제어 해저드용)는 불필요해진다.
- 분기 패널티가 2 사이클 → **1 사이클**로 감소한다.

다만 ID 해소에는 비용이 따른다. (a) ID 단계에 비교기/타깃 계산기를 추가해야 하고, (b) 분기 피연산자에 대한 **새로운 데이터 해저드** 가 생긴다 — 직전 ALU 명령 결과나 직전 `lw` 결과를 ID에서 비교해야 하면 ID 단계용 추가 포워딩 또는 추가 stall이 필요하다. 본 과제는 EX 해소를 채택했으므로 분기당 2개 flush(2-사이클 패널티)를 사용한다.

---

## 4. 검증 (Verification, 30%)

검증 환경: `iverilog` / `vvp`. 컴파일 시 `-DHAZARD` 매크로로 `sort.bin/data.hex` 와 `hazard_test.bin/hazard_data.hex` 를 전환한다(테스트벤치·메모리 모듈이 동일 매크로로 `$readmem` 대상을 바꾼다).

### 4.1 `sort.bin` — 단일 사이클 대비 정확성

**기대(Expectation):** 파이프라인은 단일 사이클과 동일한 ISA 의미를 구현하므로, 동일 입력에 대해 **최종 아키텍처 상태(데이터 메모리 + 레지스터 파일)가 완전히 동일** 해야 한다. 타이밍(소요 사이클 수)만 달라야 한다. 입력 `data.hex = {20, 1, 10, 5, 8}` → 오름차순 정렬 `{1, 5, 8, 10, 20}` 이 기대값이다.

**관찰(Observation):**

| 주소 | 단일 사이클 (`previous_assignment_codebase/.../sim.log`) | 파이프라인 | 판정 |
| --- | --- | --- | --- |
| dmem[0] (0x00) | 1 | 1 | ✅ |
| dmem[1] (0x04) | 5 | 5 | ✅ |
| dmem[2] (0x08) | 8 | 8 | ✅ |
| dmem[3] (0x0c) | 10 | 10 | ✅ |
| dmem[4] (0x10) | 20 | 20 | ✅ |

레지스터 파일도 일치: `x5=20, x6=5, x11=5, x13=1, x14=1, x15=4`.

**분석(Analysis):** 정렬 결과와 레지스터 값이 단일 사이클과 정확히 일치한다. 두 가지 외형적 차이는 모두 정상이며 아키텍처 상태와 무관하다.

1. **dmem[5..7]:** 단일 사이클은 미초기화로 `x`, 파이프라인은 메모리를 0으로 초기화하여 `0` 으로 보인다. 프로그램이 쓰지 않은 영역이므로 결과에 영향 없음.
2. **최종 PC 값 차이(단일 사이클 0x5c vs 파이프라인 0x4c):** 정렬 완료 후 프로그램은 배열을 재확인하는 종료 루프를 반복 실행한다. 두 시뮬레이션이 이 idle 루프의 서로 다른 지점에서 종료되었을 뿐이며, 정렬 결과는 이미 확정·안정 상태이다.

→ **파이프라인이 단일 사이클과 동일한 정답을 산출함을 확인.**

### 4.2 `hazard_test.bin` — 해저드 처리 검증

테스트 프로그램 17개 명령어, 입력 `hazard_data.hex` 의 `mem[0]=9`.

| # | PC | 기계어 | 명령어 | 의도된 해저드 | 검증 결과 |
| --- | --- | --- | --- | --- | --- |
| 0 | 0x00 | `00500093` | `addi x1, x0, 5` | — | x1=5 ✅ |
| 1 | 0x04 | `00700113` | `addi x2, x0, 7` | — | x2=7 ✅ |
| 2 | 0x08 | `002081b3` | `add x3, x1, x2` | x1=MEM/WB, x2=EX/MEM 포워딩 | x3=12 ✅ |
| 3 | 0x0c | `00118233` | `add x4, x3, x1` | x3=EX/MEM 포워딩 | x4=17 ✅ |
| 4 | 0x10 | `00218333` | `add x6, x3, x2` | x3=MEM/WB 포워딩 | x6=19 ✅ |
| 5 | 0x14 | `00100393` | `addi x7, x0, 1` | — | x7=1 |
| 6 | 0x18 | `00238393` | `addi x7, x7, 2` | x7=EX/MEM 포워딩 | x7=3 ✅ |
| 7 | 0x1c | `00138433` | `add x8, x7, x1` | x7=EX/MEM 포워딩 | x8=8 ✅ |
| 8 | 0x20 | `00000513` | `addi x10, x0, 0` | — | x10=0 |
| 9 | 0x24 | `00052483` | `lw x9, 0(x10)` | — (생산자) | x9=mem[0]=9 ✅ |
| 10 | 0x28 | `001485b3` | `add x11, x9, x1` | **load-use stall** + MEM/WB 포워딩 | x11=14 ✅ |
| 11 | 0x2c | `00108463` | `beq x1, x1, 8` | **제어 해저드 (taken→0x34)** | flush ✅ |
| 12 | 0x30 | `00152423` | `sw x1, 8(x10)` | 분기로 **squash** | mem[2] 미기록 ✅ |
| 13 | 0x34 | `02a00613` | `addi x12, x0, 42` | — (분기 타깃) | x12=42 ✅ |
| 14 | 0x38 | `03700693` | `addi x13, x0, 55` | — | x13=55 ✅ |
| 15 | 0x3c | `00d52223` | `sw x13, 4(x10)` | — | mem[1]=55 ✅ |
| 16 | 0x40 | `00000063` | `beq x0, x0, 0` | 종료용 self-loop | PC 정지 ✅ |

최종 레지스터: `x1=5, x2=7, x3=12, x4=17, x6=19, x7=3, x8=8, x9=9, x11=14, x12=42, x13=55` — 전부 기대값.
최종 데이터 메모리: `mem[0]=9`(초기값, lw가 읽음), `mem[1]=55`(#15), `mem[2]=0`(#12 squash로 미기록).

아래는 per-cycle 트레이스(테스트벤치가 매 posedge 출력)와 GTKWave 파형에서 추출한 결정적 증거이다. 세 가지 해저드 각각에 대해 트레이스 로그뿐 아니라 실제 파형 캡처로도 교차 검증하였다(시간축 단위는 ps이며, 본문의 `t=55000` = 55ns 와 같이 대응된다).

#### (A) 데이터 포워딩 (#2~#7)

EX 단계에 있는 명령어 기준으로 포워딩 신호가 정확히 assert 된다.

```
t=55000  EX=add x3,x1,x2 : FwdA=01 FwdB=10   → x1(MEM/WB)+x2(EX/MEM) = 5+7  = 12
t=65000  EX=add x4,x3,x1 : FwdA=10 FwdB=00   → x3(EX/MEM)+x1(RF)     = 12+5 = 17
t=75000  EX=add x6,x3,x2 : FwdA=01 FwdB=00   → x3(MEM/WB)+x2(RF)     = 12+7 = 19
t=95000  EX=addi x7,x7,2 : FwdA=10           → x7(EX/MEM)+2          = 1+2  = 3
t=105000 EX=add x8,x7,x1 : FwdA=10           → x7(EX/MEM)+x1(RF)     = 3+5  = 8
```

![데이터 포워딩 파형](waveform_dataforwarding.png)

**[그림 1] 데이터 포워딩 파형 (`waveform_dataforwarding.png`, 0~118ns).** `PC` 가 0x00→0x28 로 한 클럭에 한 명령씩 **stall 없이** 진행한다. `add x3` 가 EX에 있는 t=55ns 에서 `ForwardA=01`(MEM/WB←x1)·`ForwardB=10`(EX/MEM←x2)가 동시에 assert 되어 `alu_out=12`(=5+7)가 산출된다. 이어 t=65/75/95/105ns 의 `ForwardA`(`10`/`01`/`10`/`10`)와 `alu_out`(17, 19, 3, 8)이 위 트레이스 표와 정확히 일치하여, EX hazard(`10`)·MEM hazard(`01`) 판정과 우선순위가 파형에서 직접 확인된다.

`#2 add x3` 은 직전 두 명령어(addi x1, addi x2)에 모두 의존하는데, 더 최근의 `x2` 는 EX/MEM(`10`), 한 칸 더 앞선 `x1` 은 MEM/WB(`01`)에서 각각 포워딩되어 EX hazard 우선순위가 정확히 동작함을 보인다. stall 없이 모두 정답을 산출한다.

#### (B) load-use stall + 포워딩 (#9 → #10)

```
t=115000 PC=0x28 IFID=lw x9        | PCWrite=1 IF_IDWrite=1 ID_EX_Flush=0   (정상)
t=125000 PC=0x2c IFID=add x11      | PCWrite=0 IF_IDWrite=0 ID_EX_Flush=1   ← load-use STALL
t=135000 PC=0x2c IFID=add x11      | PCWrite=1 IF_IDWrite=1 ID_EX_Flush=0   (PC가 0x2c에 정지: stall 1cyc)
t=145000 PC=0x30 IFID=beq         | FwdA=01                                ← x9(MEM/WB) 포워딩 → x11=9+5=14
```

![load-use stall 파형](waveform_load_use_stall.png)

**[그림 2] load-use stall 파형 (`waveform_load_use_stall.png`, 108~160ns).** `lw x9` 가 EX에 있어 `idex_MemRead=1` 인 사이클(t=125ns)에 `PCWrite`·`IF_IDWrite` 가 0으로 떨어지고 `ID_EX_Flush` 가 1로 올라간다. 그 결과 `PC` 가 **0x2c 에서 두 클럭(125·135ns) 동안 변하지 않고**(stall), `ifid_instr` 도 `add x11`(0x001485b3)을 그대로 유지한다. stall 해제 직후 t=145ns 에 `ForwardA=01`(MEM/WB)로 적재값 `x9=9` 가 공급되어 `alu_out=14`(=9+5)가 만들어진다.

`t=125000` 에 `PCWrite=0, IF_IDWrite=0` 로 PC와 IF/ID가 freeze 되어 PC가 `0x2c` 에 한 사이클 머무르고(`t=125000`, `t=135000`), `ID_EX_Flush=1` 로 EX에 거품이 삽입된다. 한 사이클 뒤 `t=145000` 에 `FwdA=01`(MEM/WB)로 적재값 `x9=9` 가 공급되어 `x11 = 9 + 5 = 14` 가 정확히 계산된다. → **§3.2 의 "포워딩만으로 부족, stall 필요" 가 실측으로 확인됨.**

#### (C) 제어 해저드 flush (#11 beq taken)

```
t=145000 PC=0x30 IFID=beq x1,x1   | BranchTaken=0  (beq가 아직 ID)
t=155000 PC=0x34 IFID=sw x1,8(x10)| IF_ID_Flush=1 ID_EX_Flush=1 BranchTaken=1   ← beq가 EX에서 taken
t=165000 PC=0x34 IFID=0x00000000  | (IF/ID가 NOP으로 flush됨)
t=175000 PC=0x38 IFID=addi x12    | (정상 경로 재개)
```

![제어 해저드 flush 파형](waveform_flush.png)

**[그림 3] 제어 해저드 flush 파형 (`waveform_flush.png`, 108~190ns).** t=155ns 에서 `idex_Branch=1`·`alu_Z=1`(x1==x1 이므로 SUB 결과 0)로 `BranchTaken=1` 이 되고, 동시에 `IF_ID_Flush=1`·`ID_EX_Flush=1` 이 한 클럭 폭으로 assert 된다. 다음 클럭에서 `ifid_instr` 가 `0x00000000`(NOP)으로 바뀌어 잘못 인출된 `sw x1`(0x00152423)이 squash 됨이 파형에 그대로 드러난다. 분기 전후 구간 내내 `exmem_MemWrite=0` 이 유지되어 데이터 메모리 쓰기가 한 번도 일어나지 않으므로 `mem[2]` 가 0으로 남는다. 이후 `alu_out` 가 42(addi x12)·55(addi x13)로 이어지며 정상 경로가 재개된다.

`beq x1,x1,8` 은 항상 성립(taken)하며 타깃은 `0x2c + 8 = 0x34`. `t=155000` 에 beq가 EX에 도달하여 `BranchTaken=1` 과 함께 `IF_ID_Flush=1, ID_EX_Flush=1` 이 assert 된다. 그 결과:

- **결정적 증거:** 잘못된 경로의 `#12 sw x1, 8(x10)` 이 squash 되어 **`mem[2]`(주소 8)에 기록되지 않는다 → mem[2]=0**. 만약 flush가 실패했다면 `x1=5` 가 기록되어 `mem[2]=5` 가 되었을 것이다. 실제 결과 `mem[2]=0` 이 flush의 정상 동작을 입증한다.
- 분기 타깃 `#13 addi x12` 부터 정상 경로가 재개되어 `x12=42, x13=55, mem[1]=55` 가 올바르게 산출된다.

`#16 beq x0,x0,0` 은 자기 자신으로 분기하는 종료 루프로, PC가 해당 지점에서 정지(반복)함을 트레이스에서 확인했다.

→ **세 가지 해저드(데이터 / load-use / 제어)가 모두 설계 의도대로 동작함을 메모리 내용, PC 진행, flush/stall 신호로 검증 완료.**

---

## 5. 결론

- 제출 대상 18개 Verilog 모듈을 과제 명세(Table 1/2/3)에 맞게 구현하였으며, `iverilog` 컴파일 시 문법 오류가 없다(무해한 timescale 상속 경고만 발생).
- `sort.bin` 의 최종 데이터 메모리·레지스터 상태가 단일 사이클 결과와 **완전히 일치** 한다.
- `hazard_test.bin` 의 17개 명령어 각각의 의도된 해저드가 forwarding / 1-cycle stall / 2-stage flush 로 **정확히 처리** 됨을 per-cycle 트레이스, 메모리·PC 관찰, 그리고 **GTKWave 파형([그림 1~3])** 으로 교차 검증하였다.
- 구현은 특정 프로그램에 하드코딩되지 않았다(명령어/데이터 메모리를 범위 지정 없이 전체 로드하므로 임의 크기의 채점용 프로그램도 정상 동작).

---

## 6. 재현 방법 (Appendix)

```bash
cd 5-stage-pipelined-datapath/Code

# 1) sort.bin (단일 사이클 대비 정확성)
iverilog -o sim_sort.vvp *.v
vvp sim_sort.vvp          # dmem[0..4] = 1,5,8,10,20

# 2) hazard_test.bin (해저드 처리)  — -DHAZARD 로 readmem 대상 전환
iverilog -DHAZARD -o sim_haz.vvp *.v
vvp sim_haz.vvp           # mem[1]=55, mem[2]=0(squash), x11=14(load-use), FwdA/B·flush 트레이스
```

per-cycle 트레이스에는 `PC`, `IFIDinstr`, `PCWrite`, `IF_IDWrite`, `IF_ID_Flush`, `ID_EX_Flush`, `BranchTaken`, `FwdA`, `FwdB` 가 매 클럭 출력되어 stall·flush·forwarding을 직접 관찰할 수 있다. 파형은 `waveform.vcd` 로 덤프되며 `gtkwave waveform.vcd` 로 확인 가능하다. 본 보고서의 [그림 1~3]은 hazard_test.bin 실행 파형(`gtkwave waveform.vcd` → 저장 파일 `hazard_view.gtkw` 적용)에서 각각 데이터 포워딩(0~118ns), load-use stall(108~160ns), 제어 해저드 flush(108~190ns) 구간을 캡처한 것이다.

---

## 7. AI 사용 명시 (AI Usage Disclosure)

본 과제 정책에 따라 AI 사용 내역을 밝힌다.

- **사용 도구:** Claude (Anthropic) 기반 코딩 어시스턴트.
- **사용 범위:** (1) 구현된 Verilog 코드와 시뮬레이션 결과의 정적 검토 및 명세(Table 2/3) 대조, (2) `iverilog` 시뮬레이션 실행과 per-cycle 트레이스로부터 forwarding/stall/flush 동작의 검증, (3) 본 보고서의 구조화 및 작성 보조.
- **제출자 직접 수행:** [그림 1~3]의 GTKWave 파형 캡처와 그를 통한 stall·flush·forwarding 동작의 최종 검증은 제출자가 직접 수행하였다.
- **검증 책임:** 보고서에 인용된 모든 수치(레지스터/메모리 값, 트레이스 타임스탬프, 포워딩 신호, 파형)는 실제 `vvp` 시뮬레이션 출력과 파형에서 직접 확인한 값이며, 최종 설계 판단과 코드에 대한 책임은 제출자 본인에게 있다.
