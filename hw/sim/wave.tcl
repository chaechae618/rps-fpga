# Signals for the presentation screenshot: AXI bus activity, accelerator state, result.
add_wave_divider "AXI4-Lite (ARM side)"
add_wave /tb_axi/clk /tb_axi/awaddr /tb_axi/awvalid /tb_axi/wdata /tb_axi/araddr /tb_axi/rdata
add_wave_divider "Accelerator core"
add_wave /tb_axi/dut/u_core/busy /tb_axi/dut/u_core/done
add_wave -radix unsigned /tb_axi/dut/u_core/layer
add_wave -radix unsigned /tb_axi/dut/u_core/u_engine/state
add_wave -radix unsigned /tb_axi/dut/u_core/cls
add_wave -radix unsigned /tb_axi/dut/u_core/cycles
run all
