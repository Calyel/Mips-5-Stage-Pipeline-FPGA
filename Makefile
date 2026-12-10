# ==============================================================================
# Makefile - Automação de Compilação e Simulação RTL (MIPS Monociclo e Pipeline)
# Ferramentas: Icarus Verilog (iverilog / vvp), GTKWave e ModelSim
# ==============================================================================

IVERILOG ?= iverilog
VVP      ?= vvp
GTKWAVE  ?= gtkwave
VSIM     ?= vsim

BUILD_DIR := build
SRC_DIR   := src
PIPE_DIR  := pipeline
TB_DIR    := tb

RTL_SRCS  := $(wildcard $(SRC_DIR)/*.v) $(wildcard $(PIPE_DIR)/*.v)
TB_SRCS   := $(sort $(wildcard $(TB_DIR)/tb_*.v))
TB_NAMES  := $(basename $(notdir $(TB_SRCS)))

TB        ?= tb_mips_pipeline

.PHONY: all test $(TB_NAMES) wave modelsim modelsim_pipeline modelsim_sort sort clean help

all: test

$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

# Executa todos os testbenches do projeto (Monociclo + Pipeline) e valida 100% [PASS]
test: $(BUILD_DIR)
	@echo "=================================================================="
	@echo " Executando suite completa de Testbenches ($(words $(TB_NAMES)) modulos)"
	@echo "=================================================================="
	@fail=0; \
	for tb in $(TB_NAMES); do \
		echo ">>> Compilando e simulando $$tb ..."; \
		$(IVERILOG) -g2012 -o $(BUILD_DIR)/$$tb.vvp $(RTL_SRCS) $(TB_DIR)/$$tb.v || exit 1; \
		out=$$($(VVP) $(BUILD_DIR)/$$tb.vvp); \
		echo "$$out"; \
		echo ""; \
		if echo "$$out" | grep -q "\[FAIL\]"; then \
			fail=1; \
		fi; \
	done; \
	rm -f sim_*.vcd; \
	if [ $$fail -ne 0 ]; then \
		echo "[ERRO] Um ou mais testbenches falharam!"; \
		exit 1; \
	else \
		echo "=================================================================="; \
		echo " [SUCESSO] Todos os $(words $(TB_NAMES)) testbenches passaram com 100% [PASS]!"; \
		echo "=================================================================="; \
	fi

# Regra individual para rodar qualquer testbench: make tb_mips_pipeline, make tb_alu, etc.
$(TB_NAMES): %: $(BUILD_DIR)
	$(IVERILOG) -g2012 -o $(BUILD_DIR)/$@.vvp $(RTL_SRCS) $(TB_DIR)/$@.v
	$(VVP) $(BUILD_DIR)/$@.vvp

# Abre formas de onda no GTKWave (ex: make wave TB=tb_mips_pipeline)
wave: $(TB)
	$(GTKWAVE) sim_$(TB).vcd &

# Executa scripts no ModelSim
modelsim:
	$(VSIM) -do scripts/run_modelsim.do

modelsim_pipeline:
	$(VSIM) -do scripts/run_modelsim_pipeline.do

modelsim_sort:
	$(VSIM) -do scripts/run_modelsim_sort.do

# Atalho da 4a Entrega: sort/swap no pipeline + top-level da DE2-115
sort: tb_mips_pipeline_sort tb_mips_de2_115_top

clean:
	rm -rf $(BUILD_DIR) sim_*.vcd *.vcd *.vvp work transcript vsim.wlf

help:
	@echo "Alvos disponiveis:"
	@echo "  make test              - Compila e executa todos os $(words $(TB_NAMES)) testbenches"
	@echo "  make <nome_do_tb>      - Executa um testbench especifico (ex: make tb_mips_pipeline)"
	@echo "  make wave TB=<tb>      - Simula e abre formas de onda no GTKWave"
	@echo "  make modelsim          - Executa suite do Monociclo no ModelSim"
	@echo "  make modelsim_pipeline - Executa suite do Pipeline de 5 Estagios no ModelSim"
	@echo "  make sort              - 4a Entrega: sort/swap no pipeline + top-level DE2-115"
	@echo "  make modelsim_sort     - Simulacao da 4a Entrega no ModelSim (formas de onda)"
	@echo "  make clean             - Remove artefatos de simulacao"
