#!/bin/bash
# Run INSIDE the Vitis-AI 1.2.1 docker (tutorial section 3.2 3) "Quantization & Compile"):
#   cd /opt/vitis_ai_1.2.1 && ./docker_run.sh xilinx/vitis-ai-cpu:1.2.1
#   cd /workspace/rps_resnet18 && bash run_vitis_ai.sh
# Output: compile/dpu_rps_resnet18_0.elf  -> copy to project_rps/libs/inference/model/
set -e
cd "$(dirname "$0")"
source /opt/vitis_ai/conda/etc/profile.d/conda.sh 2>/dev/null || true
conda activate vitis-ai-caffe

vai_q_caffe quantize -model float/quant.prototxt -weights float/rps_resnet18.caffemodel \
    -method 1 -output_dir quantize/ -calib_iter 10

python fix_deploy.py quantize/deploy.prototxt

vai_c_caffe --prototxt quantize/deploy.prototxt --caffemodel quantize/deploy.caffemodel \
    --output_dir compile/ --net_name rps_resnet18 --arch common/arch.json

ls -l compile/
echo "OK -> compile/dpu_rps_resnet18_0.elf"
