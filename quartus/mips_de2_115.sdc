# ==============================================================================
# Synopsys Design Constraints (.sdc) - Embarque Terasic DE2-115
# Clock de entrada de 50 MHz (período = 20.000 ns) em CLOCK_50 (PIN_Y2)
# ==============================================================================

create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]
create_generated_clock -name cpu_clk -source [get_ports {CLOCK_50}] -divide_by 2 [get_registers {cpu_clk}]

derive_clock_uncertainty

# Caminhos assíncronos de I/O humano (chaves, botões, LEDs e displays de 7 segmentos)
set_false_path -from [get_ports {KEY[*]}]
set_false_path -from [get_ports {SW[*]}]
set_false_path -to   [get_ports {LEDR[*]}]
set_false_path -to   [get_ports {LEDG[*]}]
set_false_path -to   [get_ports {HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*] HEX6[*] HEX7[*]}]
