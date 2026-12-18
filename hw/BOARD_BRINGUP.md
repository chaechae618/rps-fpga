# 보드 검증 순서 (AI Starter Kit, XC7Z020)

준비된 것: RTL 시뮬레이션 비트 일치, 83.3 MHz 타이밍 통과, 블록 디자인(PS 설정 Lab 02 방식 포함), Vitis 테스트 코드.
직접 하는 것: **합성 → 구현 → 비트스트림 → Export Hardware → Vitis 실행**.

## 1. Vivado 프로젝트

이미 만들어 둠: `hw/vivado/tiny_cnn_board/tiny_cnn_board.xpr` (다시 만들려면 Vivado Tcl 콘솔에서
`cd <repo>/hw/vivado` → `source create_project.tcl`).

블록 디자인 `design_1`:

| 블록 | 설정 |
|---|---|
| `ps7` (ZYNQ7 Processing System) | M_AXI_GP0 사용, **FCLK_CLK0 = 83.33 MHz** |
| `tiny_cnn_0` (RTL 모듈 `tiny_cnn_axi`) | `s_axi` ← `ps7_axi_periph` ← `M_AXI_GP0` |
| `rst_ps7_83M` | `peripheral_aresetn` → `tiny_cnn_0/s_axi_aresetn` |
| 주소 | `tiny_cnn_0`: **0x4000_0000, 8 KB** |

## 2. PS 설정 (스크립트가 Lab 02 방식으로 적용해 둠)

Lab 02 (2-2절)와 같은 방식: **ZedBoard 프리셋 → UART1 + GPIO MIO만, Quad SPI, Timer 0 끔,
DDR 끔(프로그램은 OCM에서 실행)**, Block Automation은 "Apply Board Preset" 해제.
Lab 02와 다른 점은 PL 가속기를 쓰기 때문에 아래 3개를 **켜 둔** 것뿐이다.

| 항목 (`ps7` 더블클릭 화면) | 값 |
|---|---|
| PS-PL Configuration → AXI Non Secure Enablement → **M AXI GP0** | ✅ 켬 (Lab 02는 끔) |
| PS-PL Configuration → General → Enable Clock Resets → **FCLK_RESET0_N** | ✅ 켬 (Lab 02는 끔) |
| Clock Configuration → PL Fabric Clocks → **FCLK_CLK0** | ✅ **83.333333 MHz** (Lab 02는 끔) |
| MIO Configuration → UART1 | MIO 48..49, 115200 |
| DDR Configuration → Enable DDR | ❌ 끔 |

`ps7`을 열어 바꾸지 않았다면 그대로 진행하면 된다. 프리셋을 다시 누르면 위 표 값이 초기화되므로
그 경우 표대로 다시 맞춘다. 경고 `[PS7-6] ZedBoard preset ... does not match` 는 Lab 02와 같은 정상 경고.

## 3. 합성 → 구현 → 비트스트림

- 타이밍 요약에서 **WNS ≥ 0** 확인 (단독 구현 결과 WNS +0.568 ns @83.3 MHz)
- **File → Export → Export Hardware → Include bitstream** → `design_1_wrapper.xsa`

## 4. Vitis

1. Platform: 위 `.xsa`, OS `standalone`, CPU `ps7_cortexa9_0`
2. Application: Empty (C) 또는 Hello World → 생성된 `helloworld.c` 삭제
3. `src/`에 복사: `hw/vitis/main.c`, `tiny_cnn.c`, `tiny_cnn.h`, `tiny_cnn_vectors.h`
4. `xparameters.h`에서 가속기 주소 매크로 확인 — `tiny_cnn.h`가 `XPAR_TINY_CNN_0_BASEADDR` 를 찾고,
   없으면 0x40000000 사용 (주소를 바꿨다면 `TINY_CNN_BASE` 수정)
5. Build → Run (Lab 02 5-1절과 동일)
   - 보드의 **JTAG II 포트**와 **UART 포트**를 각각 USB 케이블로 PC에 연결
   - 보드 상단 BOOT MODE 스위치를 **JTAG**으로 설정 (보드에 인쇄된 표 참고) 후 전원 ON
   - DDR이 꺼져 있으므로 프로그램은 OCM(내부 메모리)에 올라간다. 테스트 이미지 포함 약 30 KB로 충분히 들어감

테스트 벡터를 바꾸면: `python hw/vitis/gen_vectors.py` 로 `tiny_cnn_vectors.h` 재생성.

## 5. 기대 출력 (Tera Term, 115200 8N1)

```
==== Tiny CNN accelerator board test (base 0x40000000) ====
img00  label paper     hw paper     golden paper     logits [...]  93133 cycles (1117 us @83 MHz) ... BIT-EXACT
...
RESULT: 20/20 bit-exact  ->  PASS
```

- `BIT-EXACT` = 하드웨어 결과가 Python 정답 모델과 class와 logits 4개 모두 일치 (HW 검증 기준)
- 마지막 줄의 "classification vs true label"은 모델 정확도(18/20 예상)이며 HW 오류가 아님
- cycles는 시뮬레이션과 같은 **93,133** 이 나와야 함

## 6. 문제가 생기면

| 증상 | 확인 |
|---|---|
| UART 출력 없음 | PS UART MIO/보드레이트, COM 포트 |
| `ERROR -2 (timeout)` | FCLK0 활성화, `rst_ps7_83M` 연결, 주소 매크로 |
| 첫 쓰기에서 멈춤(hang) | 주소가 블록 디자인과 다름 → `TINY_CNN_BASE`, Address Editor |
| `MISMATCH` | 비트스트림이 최신 RTL/`wrom.mem`으로 만들어졌는지, `tiny_cnn_vectors.h` 재생성 여부 |
