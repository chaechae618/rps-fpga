# 가위바위보 (MNIST 예제 변형)

MNIST 예제의 뼈대는 그대로 쓴다: **카메라 → 녹색 박스(300,128 / 224×224) → ResNet18 on DPU → LCD**.
바꾼 것은 분류 대상(숫자 10개 → `rock / paper / scissors / none`)과 화면 표시(게임)뿐이다.

## 흐름

| 튜토리얼 단계 | MNIST 원본 | 가위바위보 | 어디서 |
|---|---|---|---|
| 학습 | Docker 안 Caffe(GPU) | `train.py`: PyTorch, PC CPU, ImageNet 사전학습 + 배경 합성 증강 | PC ✅ |
| 모델 테스트 | `classification.py` (Caffe) | `export_caffe.py`의 검증 단계 (OpenCV로 Caffe 파일 실행) | PC ✅ |
| 양자화, 컴파일 | `vai_q_caffe`, `vai_c_caffe` | 동일. `rps_resnet18/run_vitis_ai.sh` 한 번 실행 | **Docker** ⏸ |
| 하이브리드 컴파일 | `debug.sh` | `build_rps.sh` (Windows, Vitis 2025.2 컴파일러) | PC ✅ |
| 실행 | `start.sh` | 동일 (`sd_card_rps/`) | **보드** ⏸ |

## 파일

| 파일 | 내용 |
|---|---|
| `common.py` | 클래스 순서, 박스 위치, 전처리(회색→3채널, 0..255) — 보드 `inference.cpp`와 동일해야 함 |
| `capture.py` | 웹캠으로 내 손 사진 수집 (`data/webcam/<class>/`) |
| `model.py` | 키트의 Caffe ResNet18을 그대로 옮긴 PyTorch 모델 |
| `train.py` | 학습 → `runs/best.pt` |
| `export_caffe.py` | BN 접기 → `rps_resnet18/` (prototxt, caffemodel, 보정 이미지, Vitis-AI 스크립트) + 검증 |
| `game_demo.py` | PC 웹캠 게임 (보드 화면/규칙 재현, 내보낸 Caffe 모델 사용) |
| `../mnist_resnet18/project_rps/` | 보드 앱 (게임 로직: `libs/inference/inference.cpp` `gameUpdate()`) |
| `../build_rps.sh` | 보드 앱 빌드 + `sd_card_rps/` 생성 |

## 명령 (Git Bash, `rps/` 에서)

```bash
PY=../.venv/Scripts/python.exe
$PY capture.py                 # (권장) 내 손 사진 수집: r/p/s/n 누르고 손 움직이기, 클래스당 150장+
$PY train.py --epochs 8        # 학습 (CPU 약 30~60분)
$PY export_caffe.py            # Caffe 변환 + 검증 + Vitis-AI 패키지
$PY game_demo.py               # PC에서 게임
bash ../build_rps.sh           # 보드 앱 빌드 (elf 없으면 컴파일 확인만)
```

## Docker 단계 (보드 연결 전, 1회)

필요: BIOS 가상화(VT-x) 켜기 → WSL2 + Ubuntu → Docker → `vitis_ai_1_2_1.tar` 로드 (튜토리얼 3.1절).

```bash
# Docker 안 (튜토리얼과 같은 방식으로 실행: ./docker_run.sh xilinx/vitis-ai-cpu:1.2.1)
cd /workspace/rps_resnet18        # 이 폴더를 Vitis-AI 디렉토리에 복사해 둘 것
bash run_vitis_ai.sh              # → compile/dpu_rps_resnet18_0.elf
```
생성된 `compile/dpu_rps_resnet18_0.elf`를 `rps/rps_resnet18/compile/`에 두고 `bash build_rps.sh` →
`sd_card_rps/` 완성. 학습은 PC에서 끝났으므로 Docker는 CPU판으로 충분하다 (양자화, 컴파일 수 분).

## 보드에서

`sd_card_rps/` 내용을 SD 루트에 복사 → SW7=SD 부팅 → Tera Term 115200 →
`cd /media/sd-mmcblk0p1 && ./start.sh`. 박스에 손을 넣으면 4프레임 연속 같은 동작일 때 판정,
손을 빼면 다음 판. UART 콘솔에도 `[RPS] you ... cpu ... -> ...` 로그가 찍힌다.

## 현재 모델 (runs/final_rps.pt → rps_resnet18/float/)

| 모델 | 실제 손 사진 정확도 |
|---|---|
| CGI 손만 학습 (cgi_only_ep3.pt) | 75.4% (가위와 보를 "없음"으로 놓침) |
| + 웹캠 내 손 904장 추가 학습 (final_rps.pt) | **97.8%** (학습에 안 쓴 시간 구간 136장) |

- Caffe 변환 검증: PyTorch와 확률 차이 최대 5e-6, 300/300 일치
- 재현: `$PY train.py --init runs/cgi_only_ep3.pt --epochs 4 --lr 0.005 --cgi-frac 0.5`
- 확인: `$PY eval_webcam.py --ckpt runs/final_rps.pt --heldout`

## 정확도를 올리려면

CGI 손 사진만으로는 실제 카메라와 차이가 있다(MNIST 실패 원인과 같은 종류).
`capture.py`로 **실제 카메라에서** 클래스당 150장 이상(손 위치, 각도, 거리, 조명 바꿔가며) 찍고 다시
`train.py` → `export_caffe.py`. 보드 카메라 영상이 웹캠과 다르면, 보드에서 찍은 프레임도 같은 폴더에 넣으면 된다.
