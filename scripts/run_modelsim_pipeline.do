# ==============================================================================
# Script de Automação ModelSim-Intel FPGA (.do) - 3ª Entrega (Pipeline 5 Estágios)
# Projeto: Processador MIPS com Pipeline de 5 Estágios e Resolução de Hazards
# Uso no ModelSim: do scripts/run_modelsim_pipeline.do
# ==============================================================================

transcript on
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# 1. Compilação de todos os módulos RTL (src/ e pipeline/) e Testbenches (tb/)
vlog -reportprogress 300 \
    src/*.v \
    pipeline/*.v \
    tb/*.v

# 2. Execução sequencial dos testbenches unitários do Pipeline
set pipe_unit_tbs {
    tb_if_id
    tb_id_ex
    tb_ex_mem
    tb_mem_wb
    tb_mux3
    tb_forwarding_unit
    tb_hazard_detection_unit
}

foreach tb $pipe_unit_tbs {
    echo "=========================================================="
    echo "Executando testbench unitario do pipeline: $tb"
    echo "=========================================================="
    vsim -c work.$tb -do "run -all; quit -sim"
}

# 3. Simulação integrada com formas de onda do MIPS Pipeline de 5 Estágios
echo "=========================================================="
echo "Executando testbench integrado: tb_mips_pipeline"
echo "=========================================================="
vsim work.tb_mips_pipeline

add wave -divider "Clock e Controle Global"
add wave -radix bin sim:/tb_mips_pipeline/clk
add wave -radix bin sim:/tb_mips_pipeline/rst
add wave -radix bin sim:/tb_mips_pipeline/out_stall
add wave -radix bin sim:/tb_mips_pipeline/out_flush
add wave -radix bin sim:/tb_mips_pipeline/out_forward_a
add wave -radix bin sim:/tb_mips_pipeline/out_forward_b

add wave -divider "Estagio 1 (IF) e Estagio 2 (ID)"
add wave -radix hex sim:/tb_mips_pipeline/out_if_pc
add wave -radix hex sim:/tb_mips_pipeline/out_if_instruction
add wave -radix hex sim:/tb_mips_pipeline/out_id_instruction

add wave -divider "Estagio 3 (EX), Estagio 4 (MEM) e Estagio 5 (WB)"
add wave -radix hex sim:/tb_mips_pipeline/out_ex_alu_result
add wave -radix hex sim:/tb_mips_pipeline/out_mem_alu_result
add wave -radix hex sim:/tb_mips_pipeline/out_wb_write_data
add wave -radix unsigned sim:/tb_mips_pipeline/out_wb_write_reg
add wave -radix bin sim:/tb_mips_pipeline/out_wb_reg_write

run -all
wave zoom full
