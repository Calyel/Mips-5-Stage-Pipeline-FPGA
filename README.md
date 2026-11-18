# Processador MIPS com Pipeline de 5 Estágios (FPGA DE2-115)

Projeto desenvolvido para a disciplina de **Arquitetura de Sistemas Digitais e Laboratório** da **Universidade Federal do Amazonas (UFAM)**.

## Integrantes

- **Calyel Junio de Andrade dos Santos** (`calyel.santos@ufam.edu.br`)
- **Franklin Alex Ramos da Silva Junior** (`franklin.junior@ufam.edu.br`)

---

## Descrição e Objetivos

O projeto consiste na implementação modular e parametrizada em **Verilog HDL** de um processador **MIPS de 32 bits**, evoluindo da arquitetura monociclo com suporte a saltos incondicionais (`jump`) e desvios condicionais (`branch`) até o pipeline clássico de cinco estágios (**IF, ID, EX, MEM, WB**) com tratamento de *hazards* estruturais, de dados e de controle.

A carga de trabalho de validação é composta pelo algoritmo de ordenação em vetor (`sort` e `swap`), traduzido de C para Assembly MIPS e convertido em código de máquina binário de 32 bits (48 palavras).

---

## Plataforma e Ferramentas Utilizadas

- **Linguagem de Descrição de Hardware:** Verilog HDL (IEEE 1364-2005 / 2012)
- **Dispositivo FPGA Alvo:** Kit Terasic **DE2-115** — Intel Cyclone IV E (`EP4CE115F29C7`)
- **Síntese Lógica e Mapeamento:** Intel Quartus Prime Lite Edition 18.1 (`quartus/`)
- **Simulação Funcional e Temporal:**
  - ModelSim–Intel FPGA Starter Edition (`scripts/run_modelsim.do`)
  - Icarus Verilog (`iverilog` / `vvp`) + GTKWave (`Makefile`)
- **Montagem e Simulação ISA MIPS:** MARS MIPS Simulator

---

## Estrutura do Repositório

```text
├── assembly/                   # Rotinas Assembly MIPS (1ª Entrega)
│   ├── sort.asm                # Programa completo com inicialização, swap e sort
│   └── swap.asm                # Procedimento folha swap(int v[], int k)
├── memory/                     # Memória de programa em código de máquina (1ª Entrega)
│   └── program_binary.txt      # 48 palavras de 32 bits em binário
├── src/                        # Módulos RTL parametrizados em Verilog (2ª Entrega)
│   ├── pc.v                    # Registrador do Program Counter (PC)
│   ├── mux.v                   # Multiplexador 2:1 parametrizável
│   ├── adder.v                 # Somador combinacional parametrizável (PC+4 e Branch)
│   ├── sign_extender.v         # Extensor de sinal (16 bits -> 32 bits)
│   ├── shift_left_2.v          # Deslocador lógico à esquerda de 2 bits
│   ├── alu.v                   # Unidade Lógica e Aritmética (AND, OR, ADD, SUB, SLT, SLL, NOR)
│   ├── alu_control_unit.v      # Unidade de Controle da ULA
│   ├── control_unit.v          # Unidade de Controle Principal (Tipo-R, lw, sw, beq, addi, slti, j)
│   ├── register_file.v         # Banco de 32 registradores de 32 bits ($zero constante em 0)
│   ├── instruction_memory.v    # Memória de Instruções (ROM alinhada por palavra)
│   ├── data_memory.v           # Memória de Dados (RAM síncrona na escrita e combinacional na leitura)
│   └── mips_monociclo.v        # Módulo Top-Level do MIPS Monociclo com Jump
├── tb/                         # Testbenches auto-verificáveis ([PASS]/[FAIL]) (2ª Entrega)
│   ├── tb_pc.v
│   ├── tb_mux.v
│   ├── tb_adder.v
│   ├── tb_sign_extender.v
│   ├── tb_shift_left_2.v
│   ├── tb_alu.v
│   ├── tb_alu_control_unit.v
│   ├── tb_control_unit.v
│   ├── tb_register_file.v
│   ├── tb_instruction_memory.v
│   ├── tb_data_memory.v
│   └── tb_mips_monociclo.v     # Simulação integrada do caminho de dados monociclo + Jump
├── quartus/                    # Projeto configurado para Intel Quartus Prime 18.1 (DE2-115)
│   ├── mips_monociclo.qpf
│   ├── mips_monociclo.qsf
│   └── mips_monociclo.sdc
├── scripts/                    # Scripts de automação para simuladores EDA
│   └── run_modelsim.do         # Script TCL/DO para compilação e ondas no ModelSim
├── pipeline/                   # Registradores de barreira do pipeline (3ª Entrega)
├── docs/                       # Relatórios técnicos no formato IEEE
│   ├── primeiro-relatorio.pdf
│   └── segundo-relatorio.pdf
└── Makefile                    # Automação de compilação e execução de todos os testbenches
```

---

## Como Executar os Testes e Simulações

### 1. Via Linha de Comando (Icarus Verilog + Make)

Para compilar todos os módulos em `src/` e executar automaticamente os **12 testbenches** em `tb/`:

```bash
make test
```

Para executar um testbench específico ou visualizar as formas de onda no GTKWave:

```bash
make tb_mips_monociclo
make wave TB=tb_mips_monociclo
```

### 2. Via ModelSim–Intel FPGA Starter Edition

Na console `Transcript` do ModelSim, a partir da raiz do repositório:

```tcl
do scripts/run_modelsim.do
```

### 3. Via Intel Quartus Prime Lite

Abra o arquivo de projeto `quartus/mips_monociclo.qpf` no Quartus Prime (pré-configurado para a FPGA **Cyclone IV E `EP4CE115F29C7`** da placa **Terasic DE2-115**) e execute **Processing -> Start Compilation**.
