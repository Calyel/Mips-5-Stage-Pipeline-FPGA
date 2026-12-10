# Processador MIPS com Pipeline de 5 Estágios (FPGA DE2-115)

Projeto desenvolvido para a disciplina de **Arquitetura de Sistemas Digitais e Laboratório** da **Universidade Federal do Amazonas (UFAM)**.

## Integrantes

- **Calyel Junio de Andrade dos Santos** (`calyel.santos@ufam.edu.br`)
- **Franklin Alex Ramos da Silva Junior** (`franklin.junior@ufam.edu.br`)

---

## Descrição e Objetivos

O projeto consiste na implementação modular e parametrizada em **Verilog HDL** de um processador **MIPS de 32 bits**, contemplando tanto a arquitetura **Monociclo com suporte a Jump** (2ª Entrega) quanto a arquitetura **Pipeline de 5 Estágios (IF, ID, EX, MEM, WB)** com resolução completa de *hazards* estruturais, de dados (*Forwarding* e *Load-Use Stall*) e de controle (*Branch/Jump Flush*) (3ª Entrega), e finalmente a **execução completa do Bubble Sort (`sort`/`swap`) no pipeline**, com suporte a `bne`, `jal`, `jr` e `addiu`, embarcada na placa **Terasic DE2-115** (4ª Entrega).

A carga de trabalho de validação é composta pelo algoritmo de ordenação em vetor (`sort` e `swap`), traduzido de C para Assembly MIPS e convertido em código de máquina binário de 32 bits (48 palavras) (1ª Entrega).

---

## Plataforma e Ferramentas Utilizadas

- **Linguagem de Descrição de Hardware:** Verilog HDL (IEEE 1364-2005 / 2012)
- **Dispositivo FPGA Alvo:** Kit Terasic **DE2-115** — Intel Cyclone IV E (`EP4CE115F29C7`)
- **Síntese Lógica e Mapeamento:** Intel Quartus Prime Lite Edition 18.1 (`quartus/`)
- **Simulação Funcional e Temporal:**
  - ModelSim–Intel FPGA Starter Edition (`scripts/run_modelsim.do` e `scripts/run_modelsim_pipeline.do`)
  - Icarus Verilog (`iverilog` / `vvp`) + GTKWave (`Makefile`)
- **Montagem e Simulação ISA MIPS:** MARS MIPS Simulator

---

## Estrutura do Repositório

```text
├── assembly/                       # Rotinas Assembly MIPS (1ª Entrega)
│   ├── sort.asm                    # Programa completo com inicialização, swap e sort
│   ├── swap.asm                    # Procedimento folha swap(int v[], int k)
│   └── sort_hardware.asm           # Programa bare-metal realocado executado no pipeline (4ª Entrega)
├── memory/                         # Memória de programa em código de máquina (1ª Entrega)
│   ├── program_binary.txt          # 48 palavras de 32 bits em binário
│   └── program_binary_hardware.txt # Binário da versão realocada carregada na ROM (4ª Entrega)
├── src/                            # Módulos do Caminho de Dados, Controle e Top-Levels (2ª e 3ª Entregas)
│   ├── pc.v                        # Registrador do Program Counter (PC)
│   ├── mux.v                       # Multiplexador 2:1 parametrizável
│   ├── mux3.v                      # Multiplexador 3:1 parametrizável (Forwarding na ULA)
│   ├── adder.v                     # Somador combinacional parametrizável (PC+4 e Branch)
│   ├── sign_extender.v             # Extensor de sinal (16 bits -> 32 bits)
│   ├── shift_left_2.v              # Deslocador lógico à esquerda de 2 bits
│   ├── alu.v                       # Unidade Lógica e Aritmética (AND, OR, ADD, SUB, SLT, SLL, NOR)
│   ├── alu_control_unit.v          # Unidade de Controle da ULA
│   ├── control_unit.v              # Unidade de Controle Principal (Tipo-R, lw, sw, beq, bne, addi, addiu, slti, j, jal)
│   ├── register_file.v             # Banco de 32 registradores ($zero=0 e bypass interno WB->ID)
│   ├── instruction_memory.v        # Memória de Instruções (ROM alinhada por palavra)
│   ├── data_memory.v               # Memória de Dados (RAM síncrona na escrita e combinacional na leitura)
│   ├── mips_monociclo.v            # Módulo Top-Level do MIPS Monociclo com Jump (2ª Entrega)
│   ├── mips_pipeline.v             # Módulo Top-Level do MIPS Pipeline de 5 Estágios (3ª e 4ª Entregas)
│   ├── hex_7seg.v                  # Decodificador hexadecimal para display de 7 segmentos (4ª Entrega)
│   └── mips_de2_115_top.v          # Wrapper de embarque na placa DE2-115 (4ª Entrega)
├── pipeline/                       # Barreiras de Estágio e Unidades de Tratamento de Hazards (3ª Entrega)
│   ├── if_id.v                     # Registrador de barreira IF/ID (com stall e flush)
│   ├── id_ex.v                     # Registrador de barreira ID/EX (com inserção de bolha/flush)
│   ├── ex_mem.v                    # Registrador de barreira EX/MEM (com flush)
│   ├── mem_wb.v                    # Registrador de barreira MEM/WB
│   ├── forwarding_unit.v           # Unidade de Encaminhamento (EX/MEM -> EX e MEM/WB -> EX)
│   └── hazard_detection_unit.v     # Unidade de Detecção de Hazards (Load-Use Stall e Branch/Jump Flush)
├── tb/                             # Suíte de 23 Testbenches auto-verificáveis ([PASS]/[FAIL])
│   ├── tb_pc.v
│   ├── tb_mux.v
│   ├── tb_mux3.v
│   ├── tb_adder.v
│   ├── tb_sign_extender.v
│   ├── tb_shift_left_2.v
│   ├── tb_alu.v
│   ├── tb_alu_control_unit.v
│   ├── tb_control_unit.v
│   ├── tb_register_file.v
│   ├── tb_instruction_memory.v
│   ├── tb_data_memory.v
│   ├── tb_mips_monociclo.v         # Simulação integrada do MIPS Monociclo com Jump (2ª Entrega)
│   ├── tb_if_id.v
│   ├── tb_id_ex.v
│   ├── tb_ex_mem.v
│   ├── tb_mem_wb.v
│   ├── tb_forwarding_unit.v
│   ├── tb_hazard_detection_unit.v
│   ├── tb_mips_pipeline.v          # Simulação integrada do MIPS Pipeline de 5 Estágios (3ª Entrega)
│   ├── tb_hex_7seg.v               # Decodificador de 7 segmentos (4ª Entrega)
│   ├── tb_mips_pipeline_sort.v     # Verificação do sort/swap no pipeline (4ª Entrega)
│   └── tb_mips_de2_115_top.v       # Integração do top-level da DE2-115 (4ª Entrega)
├── quartus/                        # Projetos para Intel Quartus Prime 18.1 (DE2-115)
│   ├── mips_monociclo.qpf / .qsf / .sdc
│   ├── mips_pipeline.qpf  / .qsf / .sdc
│   └── mips_de2_115.qpf   / .qsf / .sdc   # Projeto de embarque completo (4ª Entrega)
├── scripts/                        # Scripts de automação para ModelSim
│   ├── run_modelsim.do             # Simulação automatizada da 2ª Entrega (Monociclo)
│   ├── run_modelsim_pipeline.do    # Simulação automatizada da 3ª Entrega (Pipeline 5 Estágios)
│   └── run_modelsim_sort.do        # Simulação automatizada da 4ª Entrega (sort/swap)
├── docs/                           # Relatórios técnicos no formato IEEE
│   ├── primeiro-relatorio.pdf
│   └── segundo-relatorio.pdf
└── Makefile                        # Automação de compilação e execução dos 23 testbenches
```

---

## Como Executar os Testes e Simulações

### 1. Via Linha de Comando (Icarus Verilog + Make)

Para compilar todos os módulos (`src/` e `pipeline/`) e executar automaticamente os **23 testbenches** em `tb/`:

```bash
make test
```

Para executar o testbench integrado do pipeline de 5 estágios ou visualizar as formas de onda no GTKWave:

```bash
make tb_mips_pipeline
make wave TB=tb_mips_pipeline

# 4ª Entrega: sort/swap no pipeline + top-level da DE2-115
make sort
make wave TB=tb_mips_pipeline_sort
```

### 2. Via ModelSim–Intel FPGA Starter Edition

Na console `Transcript` do ModelSim, a partir da raiz do repositório:

```tcl
# Para a 2ª Entrega (Monociclo):
do scripts/run_modelsim.do

# Para a 3ª Entrega (Pipeline de 5 Estágios):
do scripts/run_modelsim_pipeline.do

# Para a 4ª Entrega (sort/swap no Pipeline):
do scripts/run_modelsim_sort.do
```

### 3. Via Intel Quartus Prime Lite

Abra `quartus/mips_monociclo.qpf` (2ª Entrega) ou `quartus/mips_pipeline.qpf` (3ª Entrega) no Quartus Prime (pré-configurados para a FPGA **Cyclone IV E `EP4CE115F29C7`** da placa **Terasic DE2-115**) e execute **Processing -> Start Compilation**.

Para a **4ª Entrega (embarque na placa)**, abra `quartus/mips_de2_115.qpf` (top-level `mips_de2_115_top`, pinagem completa da DE2-115). O passo a passo de compilação, programação via JTAG e demonstração está em [`docs/MANUAL_EMBARQUE_QUARTUS_DE2_115.md`](docs/MANUAL_EMBARQUE_QUARTUS_DE2_115.md).

---

## Resultados da 4ª Entrega (Simulação)

| Métrica | Valor |
| --- | --- |
| Vetor | `[5, 4, 3, 2, 1]` → `[1, 2, 3, 4, 5]` |
| Ciclos até o `halt` | 356 |
| Chamadas a `swap` (`jal`) / retornos (`jr`) | 10 / 11 |
| `bne` tomados | 5 |
| Forwarding EX/MEM / MEM/WB | 80 / 43 ciclos |
| Load-Use Stalls / Flushes | 20 / 68 |
| Testbenches | 23/23 com 100% `[PASS]` |
