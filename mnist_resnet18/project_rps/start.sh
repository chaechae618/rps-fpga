#!/bin/bash

if [ -f /media/sd-mmcblk0p1/libs/libmodules.so.1.0.0 ]
then
	ln -sf /media/sd-mmcblk0p1/libs/libmodules.so.1.0.0 /usr/lib/libmodules.so.1
	ln -sf /media/sd-mmcblk0p1/libs/libmodules.so.1.0.0 /usr/lib/libmodules.so
        echo "[libmodules] linking success!!"
else
        echo "[libmodules.so.1.0.0] not found file!!"
fi

if [ -f /media/sd-mmcblk0p1/libs/libinference.so.1.0.0 ]
then
	ln -sf /media/sd-mmcblk0p1/libs/libinference.so.1.0.0 /usr/lib/libinference.so.1
	ln -sf /media/sd-mmcblk0p1/libs/libinference.so.1.0.0 /usr/lib/libinference.so
        echo "[libinference] linking success!!"
else
        echo "[libinference.so.1.0.0] not found file!!"
fi

/media/sd-mmcblk0p1/fmcTest

