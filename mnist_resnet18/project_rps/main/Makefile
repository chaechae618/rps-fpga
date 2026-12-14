#############################################################################
# Makefile for building: libeventlog.so.1.0.0
# Project:  eventlog.pro
#############################################################################

CROSS_COMPILE = arm-linux-gnueabihf-

TARGET_NAME	= fmcTest
TARGET		= $(TARGET_NAME)
INSTALL_DIR = ../target/
INSTALL_LIB = ../target/libs/

ifeq ($(CONFIG_FMC_DEBUG),y)
OBJECTS_DIR = ../build/debug/$(TARGET_NAME)/
TARGET_DIR  = ../bin/debug/
LIB_DIR     = ../bin/debug/lib
DEFINES     += -DDEBUG
CFLAGS      += -g
CXXFLAGS    += -g
COMPILE_CFG = Debug Compiling
else
OBJECTS_DIR = ../build/release/$(TARGET_NAME)/
TARGET_DIR  = ../bin/release/
LIB_DIR     = ../bin/release/lib
DEFINES     += -DNDEBUG
CFLAGS      += -O2
CXXFLAGS    += -O2
COMPILE_CFG = Release Compiling
endif

DEFINES     +=

CC		= $(CROSS_COMPILE)gcc
CXX		= $(CROSS_COMPILE)g++
LINK	= $(CROSS_COMPILE)gcc
AR		= $(CROSS_COMPILE)ar cqs
LD		= $(CROSS_COMPILE)ld
CFLAGS		+= -Wall -fPIC -ffast-math -mcpu=cortex-a9 -mfloat-abi=hard -mfpu=neon $(DEFINES)
CXXLAGS		+= -Wall -fPIC -std=c++11 -ffast-math -mcpu=cortex-a9 -mfloat-abi=hard -mfpu=neon $(DEFINES)
LEXFLAGS	=
YACCFLAGS	= -d

MODEL = ../libs/inference/model/dpu_rps_resnet18_0.elf

INCPATH		+= -I../include
INCPATH		+= -I${SDKTARGETSYSROOT}/usr/include
INCPATH		+= -I${SDKTARGETSYSROOT}/usr/include/freetype2

LFLAGS		= -Wl,-rpath,$(LIB_DIR)

LIBS		+= -L$(LIB_DIR) -lmodules -linference $(MODEL)
LIBS		+= -L${SDKTARGETSYSROOT}/usr/lib -lopencv_core -lopencv_imgcodecs -lopencv_imgproc -lfreetype

# linking libraries of DNNDK
LIBS		+= -lhineon -ln2cube -lpthread

RANLIB			=
COPY			= cp -f
INSTALL_PROGRAM = install -m 755 -p
DEL_FILE		= rm -f
SYMLINK			= ln -sf
DEL_DIR			= rmdir
MOVE			= mv -f
CHK_DIR_EXISTS	= test -d
MKDIR			= mkdir -p

OBJECTS = $(OBJECTS_DIR)main.o

first: makedir all

####### Implicit rules

.SUFFIXES: .o .c .cpp .cc .cxx .C

.cpp.o:
	$(CXX) -c $(CXXFLAGS) $(INCPATH) -o "$@" "$<"

.c.o:
	$(CC) -c $(CFLAGS) $(INCPATH) -o "$@" "$<"

####### Build rules

makedir :
	@echo "[$(COMPILE_CFG) => $(CC)]"
	@$(CHK_DIR_EXISTS) $(OBJECTS_DIR) || $(MKDIR) $(OBJECTS_DIR)
	@$(CHK_DIR_EXISTS) $(TARGET_DIR) || $(MKDIR) $(TARGET_DIR)

all: $(TARGET_DIR)$(TARGET_NAME)

$(TARGET_DIR)$(TARGET): $(OBJECTS)
	@echo "Linking.........[$(TARGET)] [$(LIBS)]"
	@echo "CFLAGS..........[$(CFLAGS)] "
	@$(LINK) $(LFLAGS) -o $(TARGET) $(OBJECTS) $(LIBS) --sysroot=$(SDKTARGETSYSROOT)
	@$(MOVE) $(TARGET) $(TARGET_DIR)

yaccclean:
lexclean:
clean:
	-$(DEL_FILE) $(OBJECTS)
	-$(DEL_FILE) *~ core *.core


####### Compile : changes
$(OBJECTS_DIR)main.o:main.c
	@echo "Compiling.......[$<]"
	@$(CC) -c $(CFLAGS) $(INCPATH) -o $@ --sysroot=$(SDKTARGETSYSROOT) $<


####### Install
install_target: first FORCE
	@echo "Installing......[$(INSTALL_DIR)$(TARGET)]"
	@$(CHK_DIR_EXISTS) $(INSTALL_DIR) || $(MKDIR) $(INSTALL_DIR)
	@$(INSTALL_PROGRAM) "$(TARGET_DIR)$(TARGET)" "$(INSTALL_DIR)$(TARGET)"
ifneq ($(CONFIG_FMC_DEBUG),n)
	@$(CROSS_COMPILE)strip --strip-unneeded "$(INSTALL_DIR)$(TARGET)"
endif

uninstall_target:  FORCE
	@echo "Uninstalling....[$(INSTALL_DIR)$(TARGET)]"
	@$(DEL_FILE) "$(INSTALL_DIR)$(TARGET)"

install:  install_target  FORCE

uninstall: uninstall_target   FORCE

FORCE:

