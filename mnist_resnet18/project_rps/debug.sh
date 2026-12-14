#!/bin/bash

export CONFIG_FMC_DEBUG=y

make clean
make
make install

cp start.sh target/
