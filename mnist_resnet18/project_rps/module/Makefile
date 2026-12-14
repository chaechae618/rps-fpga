#############################################################################
# Makefile for building: libeventlog.so.1.0.0
# Project:  eventlog.pro
#############################################################################

####### Compiler, tools and options
MAKEFILE = Makefile

first : default

#### compile
zynq_default:
	@echo "\n"
	cd zynq && $(MAKE) -f $(MAKEFILE)

#### install
zynq_install:
	@echo "\n"
	cd zynq && $(MAKE) -f $(MAKEFILE) install

#### clean
zynq_clean:
	@echo "\n"
	cd zynq && $(MAKE) -f $(MAKEFILE) clean

default: zynq_default

install: zynq_install

clean: zynq_clean

