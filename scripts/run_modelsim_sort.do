# ==============================================================================
# Script de Automação ModelSim-Intel FPGA (.do) - 4ª Entrega
# Execução completa de sort/swap (Bubble Sort) no MIPS Pipeline de 5 Estágios
# Uso no ModelSim (a partir da raiz do repositório): do scripts/run_modelsim_sort.do
# ==============================================================================

transcript on
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# 1. Compilação de todos os módulos RTL e testbenches
vlog -reportprogress 300 \
    src/*.v \
    pipeline/*.v \
    tb/*.v

# 2. Testbenches unitários dos módulos alterados/criados na 4ª Entrega
set sort_unit_tbs {
    tb_control_unit
    tb_alu_control_unit
    tb_register_file
    tb_data_memory
    tb_id_ex
    tb_ex_mem
    tb_hazard_detection_unit
    tb_hex_7seg
    tb_mips_pipeline
    tb_mips_de2_115_top
}

foreach tb $sort_unit_tbs {
    echo "=========================================================="
    echo "Executando testbench: $tb"
    echo "=========================================================="
    vsim -c work.$tb -do "run -all; quit -sim"
}

# 3. Simulação principal com formas de onda: sort/swap no pipeline
echo "=========================================================="
echo "Executando testbench principal: tb_mips_pipeline_sort"
echo "=========================================================="
vsim work.tb_mips_pipeline_sort

add wave -divider "Clock e Controle Global"
add wave -radix bin      sim:/tb_mips_pipeline_sort/clk
add wave -radix bin      sim:/tb_mips_pipeline_sort/rst
add wave -radix bin      sim:/tb_mips_pipeline_sort/out_stall
add wave -radix bin      sim:/tb_mips_pipeline_sort/out_flush
add wave -radix bin      sim:/tb_mips_pipeline_sort/out_forward_a
add wave -radix bin      sim:/tb_mips_pipeline_sort/out_forward_b

add wave -divider "Fluxo de Controle (jal / jr / bne)"
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_if_pc
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_if_instruction
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_id_instruction
add wave -radix bin      sim:/tb_mips_pipeline_sort/sig_jal
add wave -radix bin      sim:/tb_mips_pipeline_sort/sig_jr
add wave -radix bin      sim:/tb_mips_pipeline_sort/sig_bne_taken

add wave -divider "Registradores do Mapeamento Obrigatorio"
add wave -radix hex      sim:/tb_mips_pipeline_sort/reg_a0_v
add wave -radix unsigned sim:/tb_mips_pipeline_sort/reg_a1_n
add wave -radix decimal  sim:/tb_mips_pipeline_sort/reg_s0_i
add wave -radix decimal  sim:/tb_mips_pipeline_sort/reg_s1_j
add wave -radix hex      sim:/tb_mips_pipeline_sort/reg_sp
add wave -radix hex      sim:/tb_mips_pipeline_sort/reg_ra

add wave -divider "Vetor v[0..4] na Memoria de Dados"
add wave -radix unsigned sim:/tb_mips_pipeline_sort/v0
add wave -radix unsigned sim:/tb_mips_pipeline_sort/v1
add wave -radix unsigned sim:/tb_mips_pipeline_sort/v2
add wave -radix unsigned sim:/tb_mips_pipeline_sort/v3
add wave -radix unsigned sim:/tb_mips_pipeline_sort/v4

add wave -divider "Estagios EX / MEM / WB"
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_ex_alu_result
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_mem_alu_result
add wave -radix hex      sim:/tb_mips_pipeline_sort/out_wb_write_data
add wave -radix unsigned sim:/tb_mips_pipeline_sort/out_wb_write_reg
add wave -radix bin      sim:/tb_mips_pipeline_sort/out_wb_reg_write

add wave -divider "Contadores de Auditoria"
add wave -radix decimal  sim:/tb_mips_pipeline_sort/cycles
add wave -radix decimal  sim:/tb_mips_pipeline_sort/swap_calls
add wave -radix decimal  sim:/tb_mips_pipeline_sort/ex_mem_fwd_cnt
add wave -radix decimal  sim:/tb_mips_pipeline_sort/mem_wb_fwd_cnt
add wave -radix decimal  sim:/tb_mips_pipeline_sort/stall_cnt
add wave -radix decimal  sim:/tb_mips_pipeline_sort/flush_cnt

run -all
wave zoom full
