# ==============================================================================
# Script de Automação ModelSim-Intel FPGA (.do)
# Projeto: Processador MIPS Monociclo com Jump (UFAM)
# Uso no ModelSim: do scripts/run_modelsim.do
# ==============================================================================

transcript on
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# 1. Compilação de todos os módulos RTL e Testbenches
vlog -reportprogress 300 \
    src/pc.v \
    src/mux.v \
    src/adder.v \
    src/sign_extender.v \
    src/shift_left_2.v \
    src/alu.v \
    src/alu_control_unit.v \
    src/control_unit.v \
    src/register_file.v \
    src/instruction_memory.v \
    src/data_memory.v \
    src/mips_monociclo.v \
    tb/tb_pc.v \
    tb/tb_mux.v \
    tb/tb_adder.v \
    tb/tb_sign_extender.v \
    tb/tb_shift_left_2.v \
    tb/tb_alu.v \
    tb/tb_alu_control_unit.v \
    tb/tb_control_unit.v \
    tb/tb_register_file.v \
    tb/tb_instruction_memory.v \
    tb/tb_data_memory.v \
    tb/tb_mips_monociclo.v

# 2. Execução sequencial dos testbenches unitários
set unit_tbs {
    tb_pc
    tb_mux
    tb_adder
    tb_sign_extender
    tb_shift_left_2
    tb_alu
    tb_alu_control_unit
    tb_control_unit
    tb_register_file
    tb_instruction_memory
    tb_data_memory
}

foreach tb $unit_tbs {
    echo "=========================================================="
    echo "Executando testbench unitario: $tb"
    echo "=========================================================="
    vsim -c work.$tb -do "run -all; quit -sim"
}

# 3. Simulação integrada com ondas do MIPS Monociclo com Jump
echo "=========================================================="
echo "Executando testbench integrado: tb_mips_monociclo"
echo "=========================================================="
vsim work.tb_mips_monociclo
add wave -radix hex sim:/tb_mips_monociclo/clk
add wave -radix hex sim:/tb_mips_monociclo/rst
add wave -radix hex sim:/tb_mips_monociclo/out_pc
add wave -radix hex sim:/tb_mips_monociclo/out_instruction
add wave -radix hex sim:/tb_mips_monociclo/out_alu_result
add wave -radix bin sim:/tb_mips_monociclo/dut/jump
add wave -radix hex sim:/tb_mips_monociclo/dut/pc_jump
add wave -radix hex sim:/tb_mips_monociclo/dut/pc_next
run -all
wave zoom full
