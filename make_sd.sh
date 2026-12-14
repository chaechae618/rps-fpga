#!/bin/bash
# Assemble SD-card images (tutorial "Run Application" step, Figure 4).
#   sd_card/         <- our Windows build   (mnist_resnet18/project_win/target)
#   sd_card_vendor/  <- Libertron prebuilt  (mnist_resnet18/project/target), for comparison
# Copy the CONTENTS of one folder to the root of a FAT32 SD card.
set -e
KIT="$(cd "$(dirname "$0")" && pwd)"
M="$KIT/mnist_resnet18"

make_sd() {  # $1 = target dir, $2 = output dir
    rm -rf "$2"; mkdir -p "$2/libs"
    cp "$M/boot/BOOT.BIN" "$M/boot/boot.scr" "$M/boot/image.ub" "$2/"   # Linux boot
    cp "$1/fmcTest" "$2/"                                                # app
    cp "$M/project/start.sh" "$2/"                                       # paths: /media/sd-mmcblk0p1
    cp "$1"/libs/*.so* "$2/libs/"                                        # start.sh links these
    cp "$M/common/NanumSquareRoundR.ttf" "$M/common/words.txt" "$2/"     # font + labels
    echo "== $2"; (cd "$2" && find . -type f | sort | xargs ls -l | awk '{printf "%10d  %s\n",$5,$9}')
}

make_sd "$M/project_win/target" "$KIT/sd_card"
make_sd "$M/project/target"     "$KIT/sd_card_vendor"
