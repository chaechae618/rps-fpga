# 카메라 가위바위보 게임 (보드 카메라 → 가속기 → LCD)

Libertron **7. LCD Camera Tutorial** 디자인(카메라 → DDR 프레임 버퍼 → 믹서 → 7" LCD)을 Vivado 2025.2로
옮기고, 검증이 끝난 `tiny_cnn_axi` 가속기를 추가했다.

## 하드웨어 (`create_project.tcl`, `build_bitstream.tcl`)

| 항목 | 내용 |
|---|---|
| 원본 | `vendor/` (HDL 8개, XDC, Touch IP, `VidProc.tcl` → `vendor/bd/VidProc_2025.tcl`) |
| 2025.2 수정 | 버전 체크 제거, BD를 프로젝트 안에 생성, `v_frmbuf_rd/wr 2.4 → 3.0`, `v_mix 5.2 → 6.0` (2.4/5.2는 이 칩에서 지원 종료). 레지스터 오프셋은 2025.2 드라이버로 확인 – 원본과 동일 |
| FIFO IP | `AXISFIFOForVideo` (튜토리얼 4.4 설정을 Tcl로) |
| 가속기 | `axi_interconnect_reg` M03 (50 MHz 레지스터 클럭), **0x4003_0000 / 8 KB** (0x4000_0000은 FMC 레지스터) |
| DDR | 켜짐 (원본 설정 MT41J128M16). 카메라 프레임 0x1000_0000, 오버레이 0x1200_0000 |

```
cd <repo>/hw/lcdcam
vivado -mode batch -source create_project.tcl     ;# 프로젝트 rps_cam/
vivado -mode batch -source build_bitstream.tcl    ;# rps_cam_vitis/rps_cam.xsa
```

## 소프트웨어 (`sw/`)

| 파일 | 역할 |
|---|---|
| `rps_game.c` | 메인: 카메라 프레임 → 박스(300,128,224×224) → 흑백 → 7×7 평균 → 32×32 → 가속기 → 게임 → 화면 |
| `video.c/h`, `video_regs.h` | 원본 영상 파이프라인 설정 + 믹서 레이어1(RGBA8 오버레이) 켜기 |
| `fmc.c/h`, `tp2825B.c/h`, `tp2802_def.h` | 원본 LCD/카메라 초기화 (Vitis 2025.2 SDT용 I2C, GPIO 주소 수정) |
| `overlay.c/h`, `font8x16.h` | 오버레이에 박스와 글자 그리기 (`gen_font.py`로 폰트 생성) |
| `tiny_cnn.c/h` | 가속기 드라이버 (보드 검증과 동일, 기본 주소 0x4003_0000) |

### Vitis
1. Workspace: `<repo>\hw\lcdcam\rps_cam_vitis`
2. Platform: Browse → `rps_cam.xsa`, standalone, ps7_cortexa9_0 → Build
3. Application: Empty Application, 이름 `rps_game` (**Source Files 화면에서는 아무것도 추가하지 말 것**)
4. `sw\` 의 `*.c`, `*.h` 전부를 `rps_game\src\` 에 복사 (`gen_font.py` 제외)
5. **lscript.ld는 그대로** (이번엔 DDR이 켜져 있으므로 기본값 사용)
6. Build → Run (보드: JTAG 모드, JTAG, UART 연결, FMC 카메라/LCD 모듈 장착, Tera Term 115200)

## 화면
- 위: 제목, 점수 / 가운데: 녹색 박스(손을 넣는 곳) / 왼쪽 YOU, 오른쪽 CPU / 아래: 결과
- 왼쪽 아래 작은 회색 사각형 = 가속기에 들어가는 32×32 이미지 (전처리 확인용)
- 같은 동작을 0.5초 유지하면 판정, 손을 빼고 0.5초 지나면 다음 판
- UART: 판마다 `[RPS] you … cpu … -> …`, 2초마다 `status: …`

## 알려진 한계
- 모델은 노트북 웹캠 사진으로 학습됨 → 보드 카메라 화질과 밝기가 다르면 정확도가 떨어질 수 있음
  (필요하면 보드 카메라 프레임을 모아 재학습)
- 오버레이 색: RGBA8 바이트 순서는 2025.2 드라이버 정의(A:B:G:R) 기준. 빨강/파랑이 바뀌어 보이면 `overlay.h`의 `RGBA()` 순서 수정
