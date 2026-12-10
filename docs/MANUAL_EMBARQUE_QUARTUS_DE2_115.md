# Manual de Embarque: MIPS Pipeline (sort/swap) na placa Terasic DE2-115 com Intel Quartus Prime

**Projeto:** Processador MIPS com pipeline de 5 estágios executando Bubble Sort (4ª Entrega)
**Placa:** Terasic DE2-115 (Intel Cyclone IV E `EP4CE115F29C7`)
**Ferramenta:** Intel Quartus Prime 18.1 Lite (ou mais recente) + Programmer (USB-Blaster)
**Fonte das informações da placa:** `DE2_115_User_manual.pdf`, Capítulo 4 (configuração JTAG/AS e Tabelas 4-1 a 4-5)

---

## 0. Resumo rápido (cola para o dia do laboratório)

1. Placa desligada: **SW19 em `RUN`**, todos os `SW[17:0]` para **baixo**, jumpers no padrão (JP3 1–2, JP6 3.3 V, JP7 2.5 V).
2. Ligue a fonte de 12 V e o cabo USB na porta **USB-Blaster** (a porta USB tipo B ao lado do conector de energia). Aperte o **botão vermelho de energia**.
3. Quartus: `File → Open Project → quartus/mips_de2_115.qpf` → **Start Compilation** (Ctrl+L).
4. `Tools → Programmer` → `Hardware Setup: USB-Blaster` → Mode `JTAG` → arquivo `output_files/mips_de2_115.sof` → marque **Program/Configure** → **Start**.
5. Pressione **KEY[0]**: os displays mostram `5 4 3 2 1 _ 0 0`.
6. Coloque **SW[17] = 1** (e SW[16] = 0): o vetor vai sendo ordenado ao vivo até `1 2 3 4 5 _ 1 8`, e **LEDG[7] acende**.

---

## 1. Antes de ligar a placa (checklist físico)

| Item | Posição correta | Por quê |
| --- | --- | --- |
| **SW19 (`RUN/PROG`)**, chave deslizante na borda esquerda da placa | **`RUN`** | Em `RUN` a FPGA é programada via **JTAG** (`.sof`, volátil). `PROG` serve só para gravar a EPCS64 em modo Active Serial (`.pof`). Com a chave em `PROG` o Programmer em modo JTAG falha. |
| **JP3** (cadeia JTAG do HSMC) | Pinos **1–2** fechados (padrão) | Mantém a FPGA sozinha na cadeia JTAG. |
| **JP6** (tensão do banco do GPIO/HEX4–HEX7) | **3.3 V** (padrão) | O `.qsf` declara esses pinos como `3.3-V LVTTL`. |
| **JP7** (tensão do banco de SW/KEY/LEDs/HEX0–HEX3) | **2.5 V** (padrão) | O `.qsf` declara esses pinos como `2.5 V`. |
| **SW[17:0]** | Todos para **baixo (0)** | Começa no modo pausado, com o painel principal. |
| Fonte | Adaptador de **12 V DC** da própria placa | |
| Cabo USB | Na porta **USB-Blaster** (tipo B, perto do conector de energia), **não** nas portas USB Host/Device | É a única porta que programa a FPGA. |

> [!WARNING]
> Não mexa nos jumpers JP6/JP7. Se alguém da turma anterior mudou, volte ao padrão (JP6 = 3.3 V, JP7 = 2.5 V); senão o Fitter acusa conflito de tensão de banco ou os displays ficam errados.

Ligue o **botão vermelho de energia** (POWER). Os LEDs de energia acendem e a placa roda o programa de fábrica que está na EPCS64 (isso é normal; ele some quando programarmos).

---

## 2. Abrindo e conferindo o projeto no Quartus

1. Copie o repositório `Mips-5-Stage-Pipeline-FPGA/` inteiro para o computador do laboratório (**evite caminhos com espaços ou acentos**, por exemplo `C:\mips\` ou `~/mips/`). O `.qsf` usa caminhos relativos `../src/...` e `../pipeline/...`, então a estrutura de pastas precisa ficar igual.
2. Abra o Quartus Prime → `File → Open Project...` → selecione **`quartus/mips_de2_115.qpf`**.
   - Use este projeto, **não** o `mips_pipeline.qpf`: só o `mips_de2_115` tem displays, LEDs, chaves e botões mapeados.
3. Confira em `Assignments → Device...`:
   - Family: **Cyclone IV E**, Device: **EP4CE115F29C7**.
4. Confira em `Project Navigator → Hierarchy` que o top-level é **`mips_de2_115_top`** (contendo `u_mips_pipeline` e 8× `hex_7seg`).
5. (Opcional) `Assignments → Pin Planner`: confira alguns pinos de referência:

| Sinal | Pino | Padrão de I/O |
| --- | --- | --- |
| `CLOCK_50` | `PIN_Y2` | 3.3-V LVTTL |
| `KEY[0]` (reset) | `PIN_M23` | 2.5 V |
| `KEY[1]` (passo) | `PIN_M21` | 2.5 V |
| `SW[17]` / `SW[16]` | `PIN_Y23` / `PIN_Y24` | 2.5 V |
| `LEDG[7]` (fim do sort) | `PIN_G21` | 2.5 V |
| `HEX0[0]` | `PIN_G18` | 2.5 V |
| `HEX7[0]` | `PIN_AD17` | 3.3-V LVTTL |

---

## 3. Compilação

1. `Processing → Start Compilation` (ou **Ctrl+L**, ou o botão ▶ roxo).
2. Aguarde Analysis & Synthesis → Fitter → Assembler → Timing Analyzer (normalmente 2 a 5 minutos).
3. Resultado esperado: **"Full Compilation was successful"**, com 0 erros. Warnings sobre pinos não usados, `KEY[2]`/`KEY[3]` sem carga ou "truncated value" são normais.

### Prints/relatórios para o relatório da 4ª Entrega

| Print | Onde encontrar |
| --- | --- |
| Flow Summary (elementos lógicos, registradores, pinos, memória) | `Compilation Report → Flow Summary` |
| Frequência máxima | `Compilation Report → Timing Analyzer → Slow 1200mV 85C Model → Fmax Summary` (procure o clock **`cpu_clk`**) |
| Pinagem aplicada | `Compilation Report → Fitter → Resource Section → Input Pins / Output Pins` |
| RTL do processador | `Tools → Netlist Viewers → RTL Viewer` (dê duplo clique em `u_mips_pipeline`) |

> [!NOTE]
> O `.sdc` define `CLOCK_50` (20 ns) e o clock gerado `cpu_clk` (CLOCK_50 ÷ 2 = 25 MHz no modo rápido). Se o Fmax de `cpu_clk` ficar abaixo de 25 MHz, aparece slack negativo em vermelho, mas a demonstração no modo visual (~24 Hz) e no passo-a-passo funciona do mesmo jeito. Para o modo rápido, o resultado já está pronto em menos de 15 µs.

O arquivo gerado fica em **`quartus/output_files/mips_de2_115.sof`**.

---

## 4. Programando a FPGA (JTAG)

1. `Tools → Programmer`.
2. Clique em **Hardware Setup...** → em *Currently selected hardware* escolha **USB-Blaster [USB-0]** → Close.
   - Se aparecer **"No Hardware"**, veja a seção 7 (Solução de problemas).
3. Mode: **JTAG**.
4. Se o `.sof` não aparecer na lista: **Add File...** → `output_files/mips_de2_115.sof`.
5. Marque a caixa **Program/Configure** da linha do `.sof`.
6. Clique em **Start**. A barra *Progress* deve chegar a **100% (Successful)** em poucos segundos.

Assim que a programação termina, o programa de fábrica some e o nosso processador assume a placa.

> [!IMPORTANT]
> A configuração JTAG é **volátil**: se desligar a placa, é preciso programar de novo (passo 6 deste item, sem recompilar).

---

## 5. Controles da placa no nosso projeto

### Botões (ativos em nível baixo, já com debounce em hardware)

| Botão | Função |
| --- | --- |
| **KEY[0]** | **Reset geral**: PC = 0, registradores zerados, vetor restaurado para `v = {5,4,3,2,1}` e `n = 5` |
| **KEY[1]** | **Passo único**: avança **1 ciclo de clock** do pipeline (só quando `SW[17] = 0`) |

### Chaves

| Chave | 0 | 1 |
| --- | --- | --- |
| **SW[17]** | Pausado / passo-a-passo com KEY[1] | Execução automática |
| **SW[16]** | Clock visual (~24 Hz, ordenação em ~15 s) | Clock rápido (25 MHz, termina na hora) |
| **SW[15:14]** | Modo de exibição dos displays (tabela abaixo) | |
| **SW[5:0]** | Endereço de inspeção: palavra da memória (modo 01) ou nº do registrador `SW[4:0]` (modo 10) | |

### Modos de exibição (`SW[15:14]`)

| SW15 SW14 | HEX7 … HEX0 mostram | Exemplo |
| --- | --- | --- |
| **0 0** | Painel principal: `v[0] v[1] v[2] v[3] v[4]` (HEX7…HEX3), HEX2 apagado, `PC[7:0]` em HEX1–HEX0 | `5 4 3 2 1 _ 0 0` |
| **0 1** | Memória de dados, 32 bits em hexadecimal: `dmem[SW[5:0]]` | `SW[5:0]=5` → `00000005` (n) |
| **1 0** | Banco de registradores, 32 bits em hexadecimal: `rf[SW[4:0]]` | `SW[4:0]=29` → `00000100` ($sp) |
| **1 1** | `SW[0]=0`: instrução em IF · `SW[0]=1`: resultado do estágio EX | `08000006` (halt) |

Registradores do mapeamento obrigatório (para o modo 10, em binário nas chaves `SW[4:0]`):

| Registrador | Papel | Nº | `SW4 SW3 SW2 SW1 SW0` |
| --- | --- | --- | --- |
| `$a0` | endereço de `v` | 4 | `0 0 1 0 0` |
| `$a1` | `n` | 5 | `0 0 1 0 1` |
| `$s0` | `i` | 16 | `1 0 0 0 0` |
| `$s1` | `j` | 17 | `1 0 0 0 1` |
| `$sp` | pilha | 29 | `1 1 1 0 1` |
| `$ra` | retorno | 31 | `1 1 1 1 1` |

### LEDs

| LED | Significado |
| --- | --- |
| **LEDG[7]** | **Ordenação concluída** (`sort_done`, clock parado no halt) |
| LEDG[6] | Execução automática em andamento |
| LEDG[5] | Pulso do clock da CPU |
| LEDG[4] | Escrita no banco de registradores (estágio WB) |
| LEDG[3] / LEDG[2] | **Forwarding** ativo no operando B / A |
| LEDG[1] | **Flush** de controle (beq/bne/j/jal/jr) |
| LEDG[0] | **Load-Use stall** (bolha inserida) |
| LEDG[8] | Reset pressionado |
| LEDR[17:10] | Índice da palavra do PC (PC ÷ 4) |
| LEDR[9:5] | Registrador selecionado em `SW[4:0]` |
| LEDR[4:0] | Registrador de destino no estágio WB |

---

## 6. Roteiro de demonstração (professor / vídeo)

**Preparação:** todas as chaves para baixo, aperte **KEY[0]**.

1. **Estado inicial.** Displays: `5 4 3 2 1 _ 0 0`. "Este é o vetor `v` desordenado na memória de dados e o PC em 0."
2. **Passo-a-passo (pipeline ciclo a ciclo).** Com `SW[17] = 0`, aperte **KEY[1]** algumas vezes:
   - O PC em HEX1–HEX0 vai para `04`, `08`, `0C`… e logo depois salta para **`38`** (o `jal sort` em ID desvia o fluxo; repare no **LEDG[1]**, o flush da instrução especulativa).
   - Continue apertando e mostre **LEDG[2]/LEDG[3]** (forwarding) e **LEDG[0]** (stall load-use, nos pares `lw`→uso dentro do `sort`).
3. **Execução ao vivo.** Aperte **KEY[0]** de novo e suba **SW[17]** (com `SW[16] = 0`). O vetor vai sendo trocado nos displays em cerca de 15 s: `5 4 3 2 1` → … → **`1 2 3 4 5`**. No fim, **LEDG[7]** acende, **LEDG[6]** apaga e o PC fica parado em **`18`** (o `halt`).
4. **Conferir registradores** (`SW[15:14] = 10`):
   - `SW[4:0] = 29` → `00000100`: `$sp` restaurado (a pilha foi desempilhada corretamente).
   - `SW[4:0] = 31` → `00000010`: `$ra` = endereço de retorno para `main` após `jal sort`.
   - `SW[4:0] = 4` → `00000000` (`$a0 = v`), `SW[4:0] = 5` → `00000005` (`$a1 = n`).
   - `SW[4:0] = 16` / `17` → `00000000`: `$s0`/`$s1` (`i`, `j`) restaurados da pilha pelo epílogo do `sort`.
5. **Conferir a memória** (`SW[15:14] = 01`):
   - `SW[5:0] = 0..4` → `00000001` … `00000005` (vetor ordenado em 32 bits).
   - `SW[5:0] = 63` → `00000010`: `$ra` salvo na pilha em `0xFC` (`$sp+16`).
6. **Instrução atual** (`SW[15:14] = 11`, `SW[0] = 0`): `08000006`, o `j 0x18` do laço de parada.
7. **Modo rápido.** Volte para `SW[15:14] = 00`, aperte **KEY[0]**, suba `SW[16]` e `SW[17]`: o vetor aparece ordenado imediatamente (356 ciclos a 25 MHz ≈ 14 µs).
8. **Repetibilidade.** Aperte **KEY[0]** a qualquer momento: volta para `5 4 3 2 1`, e a execução pode ser refeita.

---

## 7. Solução de problemas

| Sintoma | Causa provável | Solução |
| --- | --- | --- |
| Programmer mostra **"No Hardware"** | Driver do USB-Blaster não instalado ou cabo na porta errada | Cabo na porta **USB-Blaster**. **Windows:** Gerenciador de Dispositivos → "USB-Blaster" → Atualizar driver → `C:\intelFPGA_lite\18.1\quartus\drivers\usb-blaster`. **Linux:** veja abaixo. |
| "Can't access JTAG chain" / falha em 0% | **SW19 em `PROG`** ou placa desligada | Coloque SW19 em **`RUN`**, confirme o botão de energia ligado e clique Start de novo. |
| Fitter: erro de I/O bank / VCCIO incompatível | `.qsf` alterado ou pinos com padrão errado | Use o `mips_de2_115.qsf` original do repositório (2.5 V em SW/KEY/LED/HEX0–HEX3[1:0]; 3.3-V LVTTL em HEX3[6:2]–HEX7 e CLOCK_50). |
| "Can't find file ../src/..." | Estrutura de pastas alterada | Mantenha `quartus/`, `src/` e `pipeline/` lado a lado dentro do repositório. |
| Displays todos acesos (`8.`) ou apagados | FPGA não programada ou reset preso | Reprograme o `.sof` e aperte KEY[0]. |
| Nada acontece com SW[17] = 1 | `LEDG[7]` já aceso (sort terminou) | Aperte **KEY[0]** para reiniciar. |
| Passo-a-passo pula vários ciclos | Botão errado | Use **KEY[1]** com SW[17] = 0 (os KEYs já têm debounce Schmitt-trigger na placa). |

### USB-Blaster no Linux

```bash
# Regra udev (executar uma vez, com sudo)
sudo tee /etc/udev/rules.d/51-usbblaster.rules > /dev/null <<'EOF'
SUBSYSTEM=="usb", ATTR{idVendor}=="09fb", ATTR{idProduct}=="6001", MODE="0666"
SUBSYSTEM=="usb", ATTR{idVendor}=="09fb", ATTR{idProduct}=="6010", MODE="0666"
SUBSYSTEM=="usb", ATTR{idVendor}=="09fb", ATTR{idProduct}=="6810", MODE="0666"
EOF
sudo udevadm control --reload-rules && sudo udevadm trigger
# Desconecte e reconecte o cabo USB, depois verifique:
~/intelFPGA_lite/18.1/quartus/bin/jtagconfig
# Esperado: "1) USB-Blaster [x-y]   020F70DD   EP3C120/EP4CE115"
```

### Programação pela linha de comando (alternativa)

```bash
cd quartus
quartus_sh --flow compile mips_de2_115
quartus_pgm -c "USB-Blaster" -m JTAG -o "p;output_files/mips_de2_115.sof"
```

---

## 8. Simulação de apoio (antes do laboratório)

No repositório (Icarus Verilog):

```bash
make sort        # tb_mips_pipeline_sort + tb_mips_de2_115_top
make test        # suíte completa: 23 testbenches, 100% [PASS]
```

No ModelSim (Transcript, a partir da raiz do repositório):

```tcl
do scripts/run_modelsim_sort.do
```

As formas de onda mostram `out_if_pc`, os sinais `jal`/`jr`/`bne`, os registradores `$a0`, `$a1`, `$s0 (i)`, `$s1 (j)`, `$sp`, `$ra`, o vetor `v[0..4]` sendo ordenado e os contadores de forwarding/stall/flush. São bons prints para o relatório.

Resultado de referência da simulação: **356 ciclos**, 10 chamadas a `swap`, 11 `jr`, 5 `bne` tomados, 80 ciclos com forwarding EX/MEM, 43 com MEM/WB, 20 stalls load-use e 68 flushes.
