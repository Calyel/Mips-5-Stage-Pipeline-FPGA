# ==============================================================================
# Synopsys Design Constraints (.sdc) - MIPS Pipeline 5 Estágios (DE2-115)
# Clock principal de 50 MHz (período de 20.0 ns)
# ==============================================================================

create_clock -name {clk} -period 20.000 -waveform { 0.000 10.000 } [get_ports {clk}]
derive_clock_uncertainty
set_false_path -from [get_ports {rst}] -to [all_registers]
