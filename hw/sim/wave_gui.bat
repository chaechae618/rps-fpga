@echo off
rem Opens the Vivado simulator (xsim) GUI with the AXI testbench waveform, for screenshots.
rem   double-click, or run from any folder. Needs Vivado 2025.2.
setlocal
set "VIV=C:\AMDDesignTools\2025.2\Vivado\bin"
if defined XILINX_VIVADO set "VIV=%XILINX_VIVADO%\bin"
if not exist "%VIV%\xsim.bat" (
  echo Vivado not found at %VIV%  - edit VIV in this file.
  pause & exit /b 1
)
set "MODE=-gui"
if /i "%~1"=="batch" set "MODE=-R"

cd /d "%~dp0"
if not exist work mkdir work
cd work
copy /y ..\..\export\wrom.mem . >nul
copy /y ..\..\export\brom.mem . >nul

set R=..\..\rtl
call "%VIV%\xvlog.bat" -nolog -i ..\..\export %R%\fmap_ram.v %R%\rom_sync.v %R%\mac_lane.v %R%\requant.v %R%\conv_engine.v %R%\tiny_cnn_core.v %R%\tiny_cnn_axi.v || goto :err
call "%VIV%\xvlog.bat" -nolog -sv ..\..\tb\tb_axi.sv || goto :err
call "%VIV%\xelab.bat" -nolog -debug typical -timescale 1ns/1ps tb_axi -s tb_axi_wave || goto :err
if /i "%MODE%"=="-R" (
  call "%VIV%\xsim.bat" -nolog tb_axi_wave -tclbatch ../wave.tcl -tclbatch ../quit.tcl
) else (
  call "%VIV%\xsim.bat" -nolog tb_axi_wave -gui -tclbatch ../wave.tcl
)
exit /b 0
:err
echo Compile failed - see xvlog.log / elaborate.log in hw\sim\work
pause
exit /b 1
