#############################################################################
# Makefile for building: libeventlog.so.1.0.0
# Project:  eventlog.pro
#############################################################################

CROSS_COMPILE = arm-linux-gnueabihf-

TARGET_NAME	= libmodules
INSTALL_DIR = ../../target/libs/

ifeq ($(CONFIG_FMC_DEBUG),y)
OBJECTS_DIR	= ../../build/debug/$(TARGET_NAME)/
TARGET_DIR	= ../../bin/debug/lib/
DEFINES 	+= -DDEBUG
CFLAGS		+= -g 
CXXFLAGS	+= -g
COMPILE_CFG	= Debug Compiling
else
OBJECTS_DIR	= ../../build/release/$(TARGET_NAME)/
TARGET_DIR	= ../../bin/release/lib/
DEFINES 	+= -DNDEBUG
CFLAGS		+= -O2
CXXFLAGS	+= -O2
COMPILE_CFG	= Release Compiling
endif

DEFINES		+=

CC			= $(CROSS_COMPILE)gcc
CXX			= $(CROSS_COMPILE)g++
LINK		= $(CROSS_COMPILE)gcc
AR			= $(CROSS_COMPILE)ar cqs
CFLAGS		+= -Wall -fPIC -ffast-math -mcpu=cortex-a9 -mfloat-abi=hard -mfpu=neon $(DEFINES)
CXXLAGS		+= -Wall -fPIC -std=c++11 -ffast-math -mcpu=cortex-a9 -mfloat-abi=hard -mfpu=neon $(DEFINES)
LEXFLAGS	= 
YACCFLAGS	= -d

# changes
INCPATH		+= -I../../include

# changes
LFLAGS		= -shared -Wl,-soname,$(TARGET_NAME).so.1
LIBS		= 

INSTALL_PROGRAM = install -m 755 -p
DEL_FILE	= rm -f
SYMLINK		= ln -sf
DEL_DIR		= rmdir
MOVE		= mv -f
CHK_DIR_EXISTS= test -d
MKDIR		= mkdir -p

####### Files : changes
OBJECTS		=						\
		$(OBJECTS_DIR)tp2825B.o	\
		$(OBJECTS_DIR)i2c.o			\
		$(OBJECTS_DIR)mmap.o		\
		$(OBJECTS_DIR)zynq.o

DESTDIR		= $(TARGET_DIR)
TARGET		= $(TARGET_NAME).so.1.0.0
TARGETA		= $(TARGET_DIR)$(TARGET_NAME).a
TARGETD		= $(TARGET_NAME).so.1.0.0
TARGET0		= $(TARGET_NAME).so
TARGET1		= $(TARGET_NAME).so.1
TARGET2		= $(TARGET_NAME).so.1.0

first: makedir all
####### Implicit rules

.SUFFIXES: .o .c .cpp .cc .cxx .C

.cpp.o:
	$(CXX) -c $(CXXFLAGS) $(INCPATH) -o "$@" "$<"

.c.o:
	$(CC) -c $(CFLAGS) $(INCPATH) -o "$@" "$<"

####### Build rules

makedir :
	@echo "[$(COMPILE_CFG) : $(CC)]"
	@$(CHK_DIR_EXISTS) $(INSTALL_DIR) || $(MKDIR) $(INSTALL_DIR) 
	@$(CHK_DIR_EXISTS) $(OBJECTS_DIR) || $(MKDIR) $(OBJECTS_DIR) 
	@$(CHK_DIR_EXISTS) $(TARGET_DIR) || $(MKDIR) $(TARGET_DIR) 

#all: $(TARGET_DIR)$(TARGET)
all: staticlib $(TARGET_DIR)$(TARGET)

$(TARGET_DIR)$(TARGET): $(OBJECTS)
	@$(DEL_FILE) $(TARGET) $(TARGET0) $(TARGET1) $(TARGET2)
	@echo "Linking.........[$(TARGET)]"
	@echo "CFLAGS...[$(CFLAGS)]"
	@$(LINK) $(LFLAGS) -o $(TARGET) $(OBJECTS) $(LIBS) $(OBJCOMP) --sysroot=$(SDKTARGETSYSROOT)
	@ln -s $(TARGET) $(TARGET0)
	@ln -s $(TARGET) $(TARGET1)
	@ln -s $(TARGET) $(TARGET2)
	@$(DEL_FILE) $(TARGET_DIR)$(TARGET)
	@$(DEL_FILE) $(TARGET_DIR)$(TARGET0)
	@$(DEL_FILE) $(TARGET_DIR)$(TARGET1)
	@$(DEL_FILE) $(TARGET_DIR)$(TARGET2)
	@$(MOVE) $(TARGET) $(TARGET0) $(TARGET1) $(TARGET2) $(TARGET_DIR)

staticlib: $(TARGETA)

$(TARGETA): $(OBJECTS)
	-$(DEL_FILE) $(TARGETA) 
	$(AR) $(TARGETA) $(OBJECTS)

yaccclean:
lexclean:
clean:
	-$(DEL_FILE) $(OBJECTS)
	-$(DEL_FILE) *~ core *.core


####### Compile : changes
$(OBJECTS_DIR)tp2825B.o: tp2825B.c
	@echo "Compiling.......[$<]"
	@$(CC) -c $(CFLAGS) $(INCPATH) -o $@ --sysroot=$(SDKTARGETSYSROOT) $<
$(OBJECTS_DIR)i2c.o: i2c.c
	@echo "Compiling.......[$<]"
	@$(CC) -c $(CFLAGS) $(INCPATH) -o $@ --sysroot=$(SDKTARGETSYSROOT) $<
$(OBJECTS_DIR)mmap.o: mmap.c
	@echo "Compiling.......[$<]"
	@$(CC) -c $(CFLAGS) $(INCPATH) -o $@ --sysroot=$(SDKTARGETSYSROOT) $<
$(OBJECTS_DIR)zynq.o: zynq.c
	@echo "Compiling.......[$<]"
	@$(CC) -c $(CFLAGS) $(INCPATH) -o $@ --sysroot=$(SDKTARGETSYSROOT) $<


####### Install

install: first
	@echo "Installing......[$(INSTALL_DIR)$(TARGET)]"
	@$(CHK_DIR_EXISTS) $(INSTALL_DIR) || $(MKDIR) $(INSTALL_DIR) 
	@$(INSTALL_PROGRAM) "$(TARGET_DIR)$(TARGET)" "$(INSTALL_DIR)$(TARGET)"
ifneq ($(CONFIG_FMC_DEBUG),y)
	@$(CROSS_COMPILE)strip --strip-unneeded "$(INSTALL_DIR)$(TARGET)"
endif
	@$(SYMLINK) "$(TARGET)" "$(INSTALL_DIR)$(TARGET0)"
	@$(SYMLINK) "$(TARGET)" "$(INSTALL_DIR)$(TARGET1)"
	@$(SYMLINK) "$(TARGET)" "$(INSTALL_DIR)$(TARGET2)"

uninstall:
	@echo "Uninstalling....[/$(INSTALL_DIR)$(TARGET)]"
	@$(DEL_FILE) "$(INSTALL_DIR)$(TARGET)"
	@$(DEL_FILE) "$(INSTALL_DIR)$(TARGET0)"
	@$(DEL_FILE) "$(INSTALL_DIR)$(TARGET1)"
	@$(DEL_FILE) "$(INSTALL_DIR)$(TARGET2)"

