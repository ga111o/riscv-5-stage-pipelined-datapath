# 구현 평가 보고서 — 5-Stage Pipelined Datapath

**평가 대상:** `Code/` 의 Verilog 구현
**기준:** `assignemnt.md` (기능 명세, Table 1/2/3, 채점 기준)
**평가 방법:** 코드 정적 검토 + iverilog 시뮬레이션(`sort.bin`, `hazard_test.bin`) 실행 검증
**결론:** **assignment 요구사항을 충실히, 그리고 올바르게 구현함.** 두 테스트 프로그램 모두 정답을 산출하며, 세 가지 hazard(데이터/load-use/제어)가 모두 정상 동작함.

---

## 1. 종합 판정

| 항목 | 상태 |
| --- | --- |
| 제출 대상 18개 `.v` 파일 존재 | ✅ 모두 존재 (+ `tb_pipeline_datapath.v`) |
| 모듈 인터페이스 (Table 2) 일치 | ✅ 전부 일치 |
| Forwarding 인코딩 (Table 3) 일치 | ✅ 일치 |
| `sort.bin` 결과 = 단일 사이클 결과 | ✅ 완전 일치 (1,5,8,10,20) |
| `hazard_test.bin` hazard 처리 | ✅ 전부 정상 (forward / stall / flush) |
| 컴파일 (iverilog) | ✅ 에러 없음 (무해한 timescale 경고만) |
| `report.pdf` | ❌ 미작성 (코드 외 산출물) |

---

## 2. 시뮬레이션 검증 결과

### 2.1 `sort.bin` (정확성: 단일 사이클 대비)

파이프라인 최종 데이터 메모리가 단일 사이클(`previous_assignment_codebase/Code/sim.log`)과 **완전히 동일**:

| addr | 단일 사이클 | 파이프라인 | 판정 |
| --- | --- | --- | --- |
| dmem[0] | 1 | 1 | ✅ |
| dmem[1] | 5 | 5 | ✅ |
| dmem[2] | 8 | 8 | ✅ |
| dmem[3] | 10 | 10 | ✅ |
| dmem[4] | 20 | 20 | ✅ |

입력 `data.hex` = {20,1,10,5,8} → 오름차순 정렬 {1,5,8,10,20} 정확. 레지스터 파일(x5,x6,x11,x13,x14,x15) 값도 단일 사이클과 일치. (파이프라인은 미사용 영역을 0으로 초기화하므로 단일 사이클의 `x` 대신 0이 보이는 차이만 존재 — 정상.)

### 2.2 `hazard_test.bin` (hazard 처리)

17개 명령어 디코딩 및 의도된 hazard:

| # | PC | 명령어 | 의도된 hazard | 결과 |
| --- | --- | --- | --- | --- |
| 0 | 0x00 | `addi x1, x0, 5` | — | x1=5 ✅ |
| 1 | 0x04 | `addi x2, x0, 7` | — | x2=7 ✅ |
| 2 | 0x08 | `add x3, x1, x2` | EX/MEM(x2)+MEM/WB(x1) forward | x3=12 ✅ |
| 3 | 0x0c | `add x4, x3, x1` | EX/MEM(x3) forward | x4=17 ✅ |
| 4 | 0x10 | `add x6, x3, x2` | MEM/WB(x3) forward | x6=19 ✅ |
| 5 | 0x14 | `addi x7, x0, 1` | — | x7=1 |
| 6 | 0x18 | `addi x7, x7, 2` | EX/MEM(x7) forward | x7=3 ✅ |
| 7 | 0x1c | `add x8, x7, x1` | EX/MEM(x7) forward | x8=8 ✅ |
| 8 | 0x20 | `addi x10, x0, 0` | — | x10=0 |
| 9 | 0x24 | `lw x9, 0(x10)` | — | x9=mem[0]=9 ✅ |
| 10 | 0x28 | `add x11, x9, x1` | **load-use stall** + forward | x11=14 ✅ |
| 11 | 0x2c | `beq x1, x1, 8` | **제어 hazard (taken)** → 0x34 | flush ✅ |
| 12 | 0x30 | `sw x1, 8(x10)` | branch로 **squash됨** | mem[2] 미기록 ✅ |
| 13 | 0x34 | `addi x12, x0, 42` | — | x12=42 ✅ |
| 14 | 0x38 | `addi x13, x0, 55` | — | x13=55 ✅ |
| 15 | 0x3c | `sw x13, 4(x10)` | — | mem[1]=55 ✅ |
| 16 | 0x40 | `beq x0, x0, 0` | 종료용 self-loop | PC 정지 ✅ |

**핵심 증거:**

- **데이터 forwarding**: #2~#7 이 stall 없이 정확한 값 산출. per-cycle 트레이스에서 `FwdA/FwdB`가 `01`(MEM/WB), `10`(EX/MEM)으로 정확히 assert됨 (예: t=55000 → FwdA=01 FwdB=10).
- **load-use stall**: t=125000 에서 `PCWrite=0, IF_IDWrite=0, ID_EX_Flush=1` → PC가 0x2c에 한 사이클 정지(t=125000, 135000). 이후 forwarding으로 x11=14 정확.
- **제어 hazard flush**: t=155000 에서 `IF_ID_Flush=1, ID_EX_Flush=1, BranchTaken=1`. 다음 사이클 IF/ID = NOP(0x0). **branch가 taken되어 #12 `sw x1,8(x10)`가 squash → dmem[2]가 0으로 유지**됨이 flush 정상 동작의 결정적 증거 (flush 실패 시 dmem[2]=5가 됨).

---

## 3. 모듈별 적합성 (Table 2 / Table 3 대조)

### 3.1 직접 구현한 스켈레톤 모듈

- **`reg_if_id.v`** — 우선순위 `reset_n > flush > (IF_IDWrite ? load : hold)`. `flush` 시 NOP, `!IF_IDWrite` 시 값 유지(stall). ✅ 명세대로.
- **`reg_id_ex.v`** — `flush` 시 모든 제어신호 + 데이터를 0으로 클리어(bubble 삽입), write-enable 없음. ✅
- **`reg_ex_mem.v` / `reg_mem_wb.v`** — flush/stall 없는 순수 래치(reset에만 클리어). ✅ EX 도달 명령은 정상 경로이므로 flush 불필요 — 올바른 설계.
- **`hazard_detection_unit.v`** — load-use: `ID_EX_MemRead && (Rd==Rs1 || Rd==Rs2)` → `PCWrite=0,IF_IDWrite=0,ID_EX_Flush=1`. 제어: `BranchTaken` → `IF_ID_Flush=1, ID_EX_Flush=1`. 인터페이스/동작 모두 Table 2 일치. ✅
- **`forwarding_unit.v`** — EX hazard `2'b10`(최우선), MEM hazard `2'b01`(EX가 처리 안한 경우만), `RegisterRd!=0`(x0) 가드 포함. Table 3 인코딩 정확. ✅
- **`mux32.v` / `mux32_3.v`** — 2:1 / 3:1. `mux32_3` 의 sel 인코딩(`00→a, 10→b, 01→c`)이 Table 3과 정확히 매핑. ✅
- **`pipeline_datapath.v`** — 5단계 결선 정확. forwarding mux가 ALU 두 피연산자 **및 branch 비교**를 모두 공급, store 데이터로 forwarding된 rData2 사용. ✅

### 3.2 인터페이스 일치

`pipeline_datapath, PC_register, Instruction_memory, next_pc_logic, Control_unit, rf, ImmGen_unit, alu, ALU_control_unit, Data_memory, Reg_if_id, Reg_id_ex, Reg_ex_mem, Reg_mem_wb, Hazard_detection_unit, Forwarding_unit` 의 포트가 모두 Table 2와 일치. (`Data_memory`는 Table 2가 생략한 `clk`/`mem_read`를 추가로 가지나 기능상 타당 — 동기 write/게이팅된 read에 필요.)

---

## 4. 주목할 만한(올바른) 설계 결정

1. **Branch를 EX 단계에서 해소** — `next_pc_logic`에 EX 단계 PC/flag를 공급. taken 시 잘못 인출된 2개 명령(IF/ID + ID/EX)을 flush. (보고서의 "ID 단계 해소 시 flush 개수" 논의에 직접 연결됨.)
2. **`rf.v`가 negedge에 write** — WB→ID 3-apart RAW를 별도 bypass mux 없이 해소(같은 사이클 후반부에 기록값을 ID가 읽음). 코드 주석에도 근거 명시.
3. **store 데이터에 forwarding 적용** — `write_data_in = fwd_rData2` (ForwardB 경유). 흔히 빠뜨리는 부분을 정확히 처리.
4. **branch 비교에 forwarding된 피연산자 사용** — EX의 ALU 입력 A/B가 forwarding mux 출력이므로 branch도 최신값으로 비교.
5. **명령어 메모리가 전체 영역 로드**(하드코딩된 크기 X) — 채점용 미지 프로그램에 대비한 올바른 처리.

---

## 5. 점검 항목 및 조치 결과

1. ✅ **[수정 완료] `data_memory.v`의 `$readmemh` 범위 하드코딩** — 기존 `$readmemh("data.hex", mem, 0, 4)`(5워드만 로드)를 `$readmemh("data.hex", mem)`(전체 로드)로 변경. 채점용 추가 프로그램이 5워드 초과 데이터를 써도 잘리지 않음. instruction_memory의 전체 로드 방식과 일관, §4 하드코딩 금지에 부합. **변경 후 sort/hazard 결과 동일함을 재시뮬레이션으로 확인.** (이전 과제 파일도 동일하게 `(0,4)` 범위를 갖고 있었음 — 즉 reuse 과정에서 따라온 패턴.)
2. **timescale 경고** — 일부 `.v`(스켈레톤/제공 모듈)에 ``` `timescale 1ns/1ps ``` 지시문이 없어 iverilog가 "inherited timescale" 경고 출력. **기능 무관, 무해**(syntax error 아님). 제공 파일(pc_register/next_pc_logic/rf) 수정을 피하기 위해 미변경으로 둠 — 필요 시 누락 파일에 지시문 추가로 제거 가능.
3. ✅ **[수정 완료] `deisgn.md`가 실제 코드/assignment.md와 불일치** — 근본 원인: design.md의 "Current state of Code/" 분석이 **assignment-7 제공 파일이 아니라 이전 과제(single-cycle)의 동명 파일**을 보고 작성됨(assignment.md §1이 경고한 함정). 이로 인해 "PCWrite 없음/BranchTaken 없음/posedge rf"라는 3개의 틀린 전제와 불필요한 우회 설계(외부 PC mux, BranchTaken 수동 합성, WB→ID bypass)가 기재됨. → design.md의 해당 섹션(Current state, Task 5, Task 6 IF·WB→ID, Notes/gotchas)을 **실제 제공 파일/Table 2 기준으로 정정**함. (구현 자체는 실제 헤더에 결선되어 있어 애초에 정확했음 — 오류는 design.md에만 존재.)
4. **`report.pdf` 미작성** — 제출물 18개 `.v`는 완비되었으나 보고서(20%+30% 배점)는 별도 작성 필요. 위 §2 검증 데이터를 그대로 근거로 활용 가능. **보고서는 정정된 design.md/실제 구현 기준으로 작성할 것.**

---

## 6. 보고서(report.pdf) 작성 시 바로 쓸 수 있는 근거

- **처리 가능한 hazard**: ① 데이터 hazard → `forwarding_unit`(EX/MEM, MEM/WB) ② load-use hazard → `hazard_detection_unit`의 1-cycle stall + forward ③ 제어 hazard → EX 해소 + IF/ID·ID/EX flush.
- **forwarding이 있어도 load-use에 stall이 필요한 이유**: load의 데이터는 MEM 단계가 끝나야 확정되므로, 바로 다음 명령의 EX 시점에는 아직 메모리 읽기 결과가 없음 → 1 사이클 buble 후 MEM/WB forwarding으로 공급. (§2.2 #10에서 실측.)
- **IF/ID·ID/EX에만 flush가 필요하고 EX/MEM·MEM/WB엔 불필요한 이유**: branch를 EX에서 해소하므로 잘못된 경로 명령은 IF/ID(=ID단)와 ID/EX(=EX 진입)에만 존재. EX를 통과한 명령은 정상 경로이므로 squash 대상이 아님.
- **ID에서 branch 해소 시**: 잘못 인출되는 명령이 1개(IF/ID)뿐이므로 flush 1개만 필요 — 현재는 EX 해소라 2개 flush. (§2.2 #11, t=155000 트레이스로 2-stage flush 실측.)

---

## 7. 재현 방법

```bash
cd 5-stage-pipelined-datapath/Code
# sort  (*.v 가 tb 포함 — tb를 따로 나열하지 말 것)
iverilog -o sim_sort.vvp *.v
vvp sim_sort.vvp        # dmem[0..4] = 1,5,8,10,20
# hazard
iverilog -DHAZARD -o sim_haz.vvp tb_pipeline_datapath.v alu.v alu_control_unit.v control_unit.v \
  data_memory.v forwarding_unit.v hazard_detection_unit.v immgen_unit.v instruction_memory.v \
  mux32.v mux32_3.v next_pc_logic.v pc_register.v pipeline_datapath.v reg_ex_mem.v reg_id_ex.v \
  reg_if_id.v reg_mem_wb.v rf.v
vvp sim_haz.vvp         # dmem[1]=55, dmem[2]=0(squash), x11=14(load-use)
```
