#############################################################################
# Makefile for building: libeventlog.so.1.0.0
# Project:  eventlog.pro
#############################################################################

####### Compiler, tools and options
MAKEFILE	= Makefile

first : make_default

#### compile
module_default:
	@echo "\n"
	cd module && $(MAKE) -f $(MAKEFILE)
libs_default:
	@echo "\n"
	cd libs && $(MAKE) -f $(MAKEFILE)
main_default:
	@echo "\n"
	cd main && $(MAKE) -f $(MAKEFILE)

#### install
module_install:
	@echo "\n"
	cd module && $(MAKE) -f $(MAKEFILE) install
libs_install:
	@echo "\n"
	cd libs && $(MAKE) -f $(MAKEFILE) install
main_install:
	@echo "\n"
	cd main && $(MAKE) -f $(MAKEFILE) install

#### clean
module_clean:
	@echo "\n"
	cd module && $(MAKE) -f $(MAKEFILE) clean
libs_clean:
	@echo "\n"
	cd libs && $(MAKE) -f $(MAKEFILE) clean
main_clean:
	@echo "\n"
	cd main && $(MAKE) -f $(MAKEFILE) clean

make_default: module_default libs_default main_default 

install: module_install libs_install main_install 

clean: module_clean libs_clean main_clean 

distclean: module_clean libs_clean main_clean 
	@echo "\n"
	rm -rf bin
	rm -rf build
	rm -rf target
	rm -rf tags
