# Tiny CNN 가속기 아키텍처 (XC7Z020-1)

> **구현 결과 (RTL `hw/rtl/`, 2026-12-01)**
> - 클럭 **83.3 MHz** (PS FCLK0 = IO PLL 1000 MHz / 12): **WNS +0.568 ns, WHS +0.143 ns, 타이밍 통과**
>   (100 MHz 시도 시 WNS −0.616 ns, Fmax ≈ 94 MHz → 파이프라인 추가 대신 주파수를 낮춤)
> - 자원: LUT 1,336 (2.5%), FF 663 (0.6%), BRAM 3.5 (2.5%), DSP 1 (0.5%)
>   — MAC 곱셈 8개는 LUT로 합성됨 (크리티컬 패스: BRAM → 8×8 곱셈 → 25b 누산)
> - 지연: **93,133 사이클/프레임 = 1.12 ms @83.3 MHz**. 재양자화를 다음 픽셀과 겹치지 않고
>   차례로 처리하도록 단순화해서, 아래 3절의 겹침 설계(64,830 사이클)보다 사이클이 많음
> - 검증: `tb_requant` 12,045 벡터, `tb_core` 20장 전 층 비트 일치, `tb_axi` 4장 일치 (`hw/sim/run_sim.sh`)
> - 합성: `vivado -mode batch -source hw/syn/build.tcl` → `hw/syn/out/*.rpt`

입력 1×32×32 uint8 → 정수 결과 4개(rock/paper/scissors/none) + class.
연산 정의(비트 단위 정답지)는 `tiny_cnn.py`의 `golden_forward()`.

## 1. 설계 방침

| 결정 | 내용 | 이유 |
|---|---|---|
| 연산기 재사용 | **MAC 레인 P=8개 하나**를 conv1→conv2→conv3→FC가 차례로 사용 | 완전 조합/층별 전용 회로 대비 DSP·LUT 최소 |
| 병렬 방향 | **출력 채널 방향** 8개 동시 (같은 입력 픽셀 1개를 8개 레인이 공유) | 사이클당 활성값 1바이트 + 가중치 8바이트만 읽으면 됨 → BRAM 포트 1개씩 |
| 풀링 결합 | 2×2 블록의 4픽셀을 연속 계산 → 재양자화 → 레인별 최댓값 레지스터 → 풀링 결과만 저장 | ReLU 맵(최대 8 KB) 저장 불필요 |
| 메모리 | 특징맵 **핑퐁 버퍼 A/B 2개(각 2 KB)** + 가중치 ROM + 바이어스 ROM, 전부 BRAM/LUTRAM | DDR 불필요 |
| 인터페이스 | AXI4-Lite 슬레이브 1개 (레지스터 + 입력 이미지 쓰기 + 결과 읽기) | PS(ARM)가 Lab 02처럼 bare-metal로 제어 |
| 클럭 | PS FCLK_CLK0 단일 클럭 (목표 100 MHz → 구현 **83.3 MHz**) | 파이프라인을 최소로 두고 주파수로 타이밍 확보 |

## 2. 층별 스케줄과 메모리 흐름

| 단계 | 입력 (버퍼) | 출력 (버퍼) | 루프 (바깥→안) | MAC 사이클 |
|---|---|---|---|---|
| L1 conv1+pool | A: 1×32×32 (1024 B) | B: 8×16×16 (2048 B) | og(1) · py(16) · px(16) · sub(4) · ic(1) · ky · kx | 32·32·9 = 9,216 |
| L2 conv2+pool | B: 8×16×16 | A: 16×8×8 (1024 B) | og(2) · py(8) · px(8) · sub(4) · ic(8) · ky · kx | 2·16·16·72 = 36,864 |
| L3 conv3+pool | A: 16×8×8 | B: 16×4×4 (256 B) | og(2) · py(4) · px(4) · sub(4) · ic(16) · ky · kx | 2·8·8·144 = 18,432 |
| FC | B: 256 B | logits 레지스터 4개 | i(256), 레인 0~3 = class 0~3 | 256 |

- `og` = 출력 채널 그룹(8개씩), `sub` = 2×2 풀링 블록 안의 위치, 패딩은 주소 범위 밖이면 0을 넣음.
- 출력 픽셀 하나(레인 8개 동시)마다 누산 `max(ic·9, 8)`사이클 (재양자화는 다음 픽셀과 겹침),
  층 끝에서 파이프라인 비우기 18사이클.
- **총 64,830 사이클 = 0.648 ms/프레임 @100 MHz** (`arch_model.py` 실측). 카메라 30 fps 대비 50배 여유.

## 3. 데이터패스 (파이프라인)

```
 counters ─▶ addr gen ─▶ [BRAM act 8b] ──┐
 (og,py,px,   (pad→0)     [ROM  w 8×8b]──┼─▶ MAC×8 (DSP48E1: A/B reg, M reg, P accumulate)
  sub,ic,ky,kx)                          │        │ acc 25b ×8
                          [ROM bias]─────┴────────┘ (첫 사이클에 bias 로드)
                                                   ▼
                     requant: acc×M (DSP) → +2^(S-1) → >>>S → clamp 0..255  (레인 공유 1개, 8사이클 직렬)
                                                   ▼
                     max-pool reg×8 (sub=0이면 대입, 이후 max)  → sub=3이면 dst 버퍼에 8바이트 기록
```

| 단계 | 사이클 | 비고 |
|---|---|---|
| S0 주소 계산 | 1 | 카운터 + `(y+ky-1)*W + (x+kx-1) + ic*H*W`, 패딩 판정 |
| S1~S2 BRAM 읽기 | 2 | BRAM 출력 레지스터 사용 (DOA_REG=1) → 타이밍 여유 |
| S3~S5 MAC | 3 | DSP48E1 AREG/BREG → MREG → PREG (누산) |
| 재양자화 | 4 | acc×M (DSP, 파이프라인 2단) → 반올림·시프트·클램프 1단 → 풀링 max 1단 |

- 재양자화 1개를 8레인이 공유하므로, 누산이 끝나면 acc 8개를 **스냅샷 레지스터**로 옮기고
  다음 픽셀 누산과 **겹쳐서** 8사이클 직렬 처리 (L1은 누산 9사이클 ≥ 재양자화 8사이클 → 정지 없음).
- 누산기 폭 **25비트**: 최대 |acc| < 2^24 (`golden_forward`가 assert로 보장, 실측은 `export/budget.json`).
- 재양자화 곱 25b×17b = 42비트 → DSP48E1 1개 (A 25b, B 18b).
- 크리티컬 패스 후보: 주소 계산(곱셈 대신 증분 카운터로 구현), 25비트 누산(DSP 내부 PREG), 클램프 비교. 전부 1단 내 → 100 MHz에서 여유 예상.

## 4. 메모리 배치

| 메모리 | 크기 | 폭 × 깊이 | 구현 |
|---|---|---|---|
| 특징맵 A | 2 KB | 8b × 2048 | BRAM18 1개 (포트A: 엔진 R/W, 포트B: AXI 이미지 쓰기) |
| 특징맵 B | 2 KB | 8b × 2048 | BRAM18 1개 |
| 가중치 ROM | 4,552 B (워드 패킹 후 5,576 B) | 64b(8레인) × 697 (L1 9 + L2 144 + L3 288 + FC 256) | BRAM36 2개 (512×72 구성 2단), `$readmemh` 초기화 |
| 바이어스 ROM | 44 × 32b | 32b × 44 | LUTRAM |
| logits | 4 × 32b | 레지스터 | |

가중치 ROM 워드 배치: `[layer][og][ic][ky][kx]` → 한 워드 = 그 위치의 8개 출력채널 가중치.
FC는 `[i]` → 레인 0~3에 class 0~3 가중치, 레인 4~7은 0.

## 5. AXI4-Lite 레지스터 맵

| 오프셋 | 이름 | R/W | 내용 |
|---|---|---|---|
| 0x000 | CTRL | W | bit0 START (1 쓰면 시작), bit1 SOFT_RESET |
| 0x004 | STATUS | R | bit0 BUSY, bit1 DONE (START 시 클리어) |
| 0x008 | CLASS | R | 0 rock, 1 paper, 2 scissors, 3 none |
| 0x010~0x01C | LOGIT0~3 | R | int32 |
| 0x020 | CYCLES | R | 마지막 추론의 사이클 수 (성능 측정) |
| 0x1000~0x1FFC | IMG[0..1023] | W | 픽셀 1개 / 워드 (하위 8비트), 버퍼 A에 기록 |

## 6. 예상 자원 (XC7Z020 대비)

| 자원 | 예상 | 보유 | 비율 |
|---|---|---|---|
| DSP48E1 | 9 (MAC 8 + 재양자화 1) | 220 | 4% |
| BRAM (36Kb 환산) | 3 (특징맵 18Kb×2 + 가중치 36Kb×2) | 140 | 2% |
| LUT | 약 1,500 | 53,200 | 3% |
| FF | 약 1,500 | 106,400 | 1.5% |

자원이 매우 남으므로 속도가 필요하면 P=16(출력 채널 전부)이나 입력 채널 병렬화로 쉽게 확장 가능.

## 7. 아키텍처 검증 (RTL 이전)

`arch_model.py`: 이 문서의 루프 순서·레인 배치·핑퐁 버퍼·풀링 결합·ROM 패킹(`export/wrom.mem`,
`brom.mem`)만으로 추론 → 테스트 벡터 20장 **전부 golden과 비트 일치** (pool1/2/3, logits).

| 파일 (`export/`) | 내용 | RTL 사용처 |
|---|---|---|
| `wrom.mem` | 697 × 64b, 한 줄 = lane7…lane0 (lane0 = 최하위 바이트) | 가중치 ROM `$readmemh` |
| `brom.mem` | 44 × 32b: b1[8] b2[16] b3[16] bfc[4] | 바이어스 ROM |
| `tiny_cnn_params.vh` | L1~L3 의 M, S, 채널 수 | `` `include `` |
| `vectors/imgNN/*.mem` | in, acc1~3, relu1~3, pool1~3, logits | 테스트벤치 기대값 |

INT8 정확도: 실제 손 사진(held-out) 89.7%, 실수 모델 91.2%.

## 8. 모듈 분할과 검증 순서

| 모듈 | 역할 | 단위 테스트 (xsim, 정답 = golden) |
|---|---|---|
| `mac_lane.v` | DSP 1개: 곱셈-누산, bias 로드 | 랜덤 벡터 vs 정수 합 |
| `requant.v` | acc×M, 반올림, 시프트, 클램프 | 경계값(음수, 포화, 반올림) + 랜덤 |
| `addr_gen.v` | 루프 카운터 7단 + 패딩 판정 | 생성 주소열 vs Python 생성 주소열 |
| `fmap_ram.v`, `weight_rom.v` | BRAM 추론 템플릿 | 읽기 지연 확인 |
| `conv_engine.v` | 위 블록 조립 + 풀링 + 층 설정 테이블 | 층별 `pool1/2/3.mem` 과 비트 일치 |
| `fc_unit` (엔진 재사용) | 256→4 | `logits.mem` 일치 |
| `tiny_cnn_top.v` | 제어 FSM (IDLE→L1→L2→L3→FC→DONE) | 테스트 벡터 20장 전부 일치 |
| `tiny_cnn_axi.v` | AXI4-Lite 래퍼 | AXI BFM으로 이미지 쓰기→START→결과 읽기 |

이후: 합성·구현(100 MHz 제약, WNS ≥ 0) → Zynq 블록 디자인(PS7 + AXI 인터커넥트 + 이 IP) →
Vitis bare-metal 앱이 테스트 벡터 20장을 넣고 golden 결과와 비교 → 보드 검증 완료.
