# ==============================================================================
# Script de Automação ModelSim-Intel FPGA (.do) - Comparativo 3ª vs 4ª Entrega
# Simula lado a lado:
#   1) Pipeline SEM tratamento de hazards (ENABLE_HAZARD_CTRL = 0)
#   2) Pipeline COM tratamento de hazards (ENABLE_HAZARD_CTRL = 1)
# Uso no ModelSim (a partir da raiz do repositório): do scripts/run_modelsim_comparacao.do
# ==============================================================================

transcript on
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

vlog -reportprogress 300 \
    src/*.v \
    pipeline/*.v \
    tb/tb_mips_pipeline_comparacao.v

vsim work.tb_mips_pipeline_comparacao

add wave -divider "Clock e Reset"
add wave -radix bin sim:/tb_mips_pipeline_comparacao/clk
add wave -radix bin sim:/tb_mips_pipeline_comparacao/rst

add wave -divider "3a Entrega SEM Tratamento (Programa Hazards)"
add wave -radix hex sim:/tb_mips_pipeline_comparacao/p3_no_pc
add wave -radix bin sim:/tb_mips_pipeline_comparacao/p3_no_stall
add wave -radix bin sim:/tb_mips_pipeline_comparacao/p3_no_flush
add wave -radix bin sim:/tb_mips_pipeline_comparacao/p3_no_fa
add wave -radix bin sim:/tb_mips_pipeline_comparacao/p3_no_fb

add wave -divider "3a Entrega SEM Tratamento (Sort - Falha Esperada)"
add wave -radix hex      sim:/tb_mips_pipeline_comparacao/sort_no_pc
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_no_v0
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_no_v1
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_no_v2
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_no_v3
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_no_v4

add wave -divider "4a Entrega COM Tratamento (Sort - Sucesso)"
add wave -radix hex      sim:/tb_mips_pipeline_comparacao/sort_ok_pc
add wave -radix bin      sim:/tb_mips_pipeline_comparacao/sort_ok_stall
add wave -radix bin      sim:/tb_mips_pipeline_comparacao/sort_ok_flush
add wave -radix bin      sim:/tb_mips_pipeline_comparacao/sort_ok_fa
add wave -radix bin      sim:/tb_mips_pipeline_comparacao/sort_ok_fb
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_ok_v0
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_ok_v1
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_ok_v2
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_ok_v3
add wave -radix unsigned sim:/tb_mips_pipeline_comparacao/sort_ok_v4

add wave -divider "Metricas da 4a Entrega"
add wave -radix decimal sim:/tb_mips_pipeline_comparacao/cycles_ok
add wave -radix decimal sim:/tb_mips_pipeline_comparacao/valid_ic_ok
add wave -radix decimal sim:/tb_mips_pipeline_comparacao/stall_cycles_ok
add wave -radix decimal sim:/tb_mips_pipeline_comparacao/flush_cycles_ok

run -all
wave zoom full
