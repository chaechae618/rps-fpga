#!/bin/bash

export CONFIG_FMC_DEBUG=n

make clean
make
make install
