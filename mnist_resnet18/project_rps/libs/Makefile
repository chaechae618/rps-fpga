#############################################################################
# Makefile for building: libeventlog.so.1.0.0
# Project:  eventlog.pro
#############################################################################

####### Compiler, tools and options
MAKEFILE	= Makefile

first : make_default

#### compile
gui_default:
	@echo "\n"
	@cd gui && $(MAKE) -f $(MAKEFILE)
inference_default:
	@echo "\n"
	@cd inference && $(MAKE) -f $(MAKEFILE)

#### install
gui_install:
	@echo "\n"
	@cd gui && $(MAKE) -f $(MAKEFILE) install
inference_install:
	@echo "\n"
	@cd inference && $(MAKE) -f $(MAKEFILE) install

#### clean
gui_clean:
	@echo "\n"
	@cd gui && $(MAKE) -f $(MAKEFILE) clean
inference_clean:
	@echo "\n"
	@cd inference && $(MAKE) -f $(MAKEFILE) clean


make_default: gui_default inference_default

install: gui_install inference_install

clean: gui_clean inference_clean

