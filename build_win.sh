#!/bin/bash
# Windows (Git Bash) replacement for the tutorial's "Hybrid Compilation" step.
# Instead of the Linux-only PetaLinux SDK installer (sdk/sdk.sh), this uses
#   - the ARM Linux cross compiler shipped with Vitis 2025.2 (GCC 13), and
#   - the board sysroot extracted from the tutorial SDK (glibc 2.32, OpenCV 4.4, DNNDK),
# so binaries link against exactly the libraries that exist on the board image.
#
# Usage:  bash build_win.sh [debug|release]     (default: debug, same as debug.sh)
#         PROJECT=project_rps bash build_win.sh  (other app copy under mnist_resnet18/)
# Output: mnist_resnet18/$PROJECT/target/  ->  copied to an SD folder by make_sd*.sh
set -e

KIT="$(cd "$(dirname "$0")" && pwd)"
PROJ="$KIT/mnist_resnet18/${PROJECT:-project_win}"
MODE="${1:-debug}"

export SDKTARGETSYSROOT="$KIT/sysroot"
TOOLCHAIN=/c/AMDDesignTools/2025.2/gnu/aarch32/nt/gcc-arm-linux-gnueabi/bin
# Git Bash coreutils first, Vitis only for GNU make.
export PATH="$PATH:/c/AMDDesignTools/2025.2/Vitis/gnuwin/bin"

# Wrappers (tools/) add what the vendor Makefiles cannot express on this toolchain:
#  -B/-L  : GCC 13 runtime objects (crtbeginS.o, libgcc.a) - --sysroot hides them
#  -fcommon: vendor headers define globals (GCC >= 10 defaults to -fno-common)
#  g++ only: compile against the board's GCC 10.2 libstdc++ headers, because the board
#            image ships libstdc++ 6.0.28 (avoids GLIBCXX_3.4.29+ missing at runtime)
export REAL_TOOLCHAIN="$TOOLCHAIN"
export GCC_RT=/c/AMDDesignTools/2025.2/gnu/aarch32/nt/gcc-arm-linux-gnueabi/cortexa9t2hf-neon-amd-linux-gnueabi/usr/lib/arm-amd-linux-gnueabi/13.4.0
export PATH="$KIT/tools:$PATH"
export CROSS_COMPILE=arm-linux-gnueabihf-   # libs/inference/Makefile expects it from the SDK env

if [ ! -d "$PROJ" ] && [ "${PROJECT:-project_win}" = project_win ]; then
    echo "[setup] copying project -> project_win (original project/ is kept untouched)"
    cp -r "$KIT/mnist_resnet18/project" "$PROJ"
fi

cd "$PROJ"
if [ "$MODE" = "release" ]; then export CONFIG_FMC_DEBUG=n; else export CONFIG_FMC_DEBUG=y; fi

rm -rf bin build target
SH=C:/PROGRA~1/Git/usr/bin/sh.exe
make SHELL=$SH clean >/dev/null
make SHELL=$SH
make SHELL=$SH install
cp start.sh target/

echo
echo "[done] $MODE build -> $PROJ/target"
ls -l target target/libs
