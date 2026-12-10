module mips_de2_115_top #(
    parameter DATA_WIDTH     = 32,
    parameter ADDR_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5,
    parameter FWD_WIDTH      = 2,
    parameter MEM_DEPTH      = 64,
    parameter SLOW_DIV_BITS  = 20,
    parameter HALT_INSTR     = 32'h0800_0006
)(
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,
    input  wire [17:0] SW,
    output wire [17:0] LEDR,
    output wire [8:0]  LEDG,
    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,
    output wire [6:0]  HEX2,
    output wire [6:0]  HEX3,
    output wire [6:0]  HEX4,
    output wire [6:0]  HEX5,
    output wire [6:0]  HEX6,
    output wire [6:0]  HEX7
);

    // =========================================================================
    // 1. Mapeamento de Controles Físicos da Placa Terasic DE2-115
    // =========================================================================
    // KEY[0] (ativo em nível baixo) : Reset Geral (restaura PC=0, registradores e v={5,4,3,2,1})
    // KEY[1] (ativo em nível baixo) : Passo único de clock (STEP) quando SW[17] = 0
    // SW[17]                        : 0 = Pausado / Passo-a-Passo | 1 = Execução Automática
    // SW[16]                        : 0 = Clock Visual (~24 Hz)   | 1 = Clock Rápido (25 MHz)
    // SW[15:14]                     : Modo de exibição nos 8 displays HEX7..HEX0:
    //   2'b00 -> Visão simultânea: v[0..4] em HEX7..HEX3 | HEX2 apagado | PC[7:0] em HEX1..HEX0
    //   2'b01 -> Memória de Dados (32 bits hex): dmem[SW[5:0]]
    //   2'b10 -> Banco de Registradores (32 bits hex): rf[SW[4:0]] ($a0=4, $a1=5, $s0=16, $s1=17, $sp=29, $ra=31)
    //   2'b11 -> Sinais internos de 32 bits: SW[0]=0 -> out_if_instruction | SW[0]=1 -> out_ex_alu_result
    // =========================================================================

    wire       rst        = ~KEY[0];
    wire       run_enable = SW[17];
    wire       fast_mode  = SW[16];
    wire [1:0] disp_mode  = SW[15:14];

    // =========================================================================
    // 2. Sincronização do Botão STEP (KEY[1]) e Geração de Clock Livre de Glitches
    // =========================================================================
    reg                       key1_sync0, key1_sync1, key1_prev;
    reg  [SLOW_DIV_BITS-1:0]  div_cnt;
    reg                       cpu_clk;
    wire                      step_pulse;
    wire                      slow_tick;

    wire                      sort_done;

    always @(posedge CLOCK_50 or posedge rst) begin
        if (rst) begin
            key1_sync0 <= 1'b1;
            key1_sync1 <= 1'b1;
            key1_prev  <= 1'b1;
        end else begin
            key1_sync0 <= KEY[1];
            key1_sync1 <= key1_sync0;
            key1_prev  <= key1_sync1;
        end
    end

    // Borda de descida de KEY[1] (botão pressionado = transição 1 -> 0)
    assign step_pulse = key1_prev & ~key1_sync1;
    assign slow_tick  = (div_cnt == {SLOW_DIV_BITS{1'b1}});

    always @(posedge CLOCK_50 or posedge rst) begin
        if (rst) begin
            div_cnt <= {SLOW_DIV_BITS{1'b0}};
            cpu_clk <= 1'b0;
        end else if (sort_done) begin
            // Mantém o clock estacionado após drenar os estágios finais no halt (PC = 0x18)
            cpu_clk <= 1'b0;
        end else if (run_enable) begin
            if (fast_mode) begin
                cpu_clk <= ~cpu_clk;
            end else begin
                div_cnt <= div_cnt + {{(SLOW_DIV_BITS-1){1'b0}}, 1'b1};
                if (slow_tick)
                    cpu_clk <= ~cpu_clk;
            end
        end else begin
            // Modo Passo-a-Passo (SW[17] = 0): gera 1 ciclo limpo por clique em KEY[1]
            div_cnt <= {SLOW_DIV_BITS{1'b0}};
            if (cpu_clk)
                cpu_clk <= 1'b0;
            else if (step_pulse)
                cpu_clk <= 1'b1;
        end
    end

    // =========================================================================
    // 3. Instanciação do Processador MIPS Pipeline de 5 Estágios
    // =========================================================================
    wire [ADDR_WIDTH-1:0]     out_if_pc;
    wire [DATA_WIDTH-1:0]     out_if_instruction;
    wire [DATA_WIDTH-1:0]     out_id_instruction;
    wire [DATA_WIDTH-1:0]     out_ex_alu_result;
    wire [DATA_WIDTH-1:0]     out_mem_alu_result;
    wire [DATA_WIDTH-1:0]     out_wb_write_data;
    wire [REG_ADDR_WIDTH-1:0] out_wb_write_reg;
    wire                      out_wb_reg_write;
    wire                      out_stall;
    wire                      out_flush;
    wire [FWD_WIDTH-1:0]      out_forward_a;
    wire [FWD_WIDTH-1:0]      out_forward_b;

    wire [REG_ADDR_WIDTH-1:0] dbg_reg_addr = SW[4:0];
    wire [DATA_WIDTH-1:0]     dbg_reg_data;
    wire [ADDR_WIDTH-1:0]     dbg_mem_addr = {{(ADDR_WIDTH-8){1'b0}}, SW[5:0], 2'b00};
    wire [DATA_WIDTH-1:0]     dbg_mem_data;
    wire [DATA_WIDTH-1:0]     dbg_v0, dbg_v1, dbg_v2, dbg_v3, dbg_v4;

    mips_pipeline #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .FWD_WIDTH(FWD_WIDTH),
        .MEM_DEPTH(MEM_DEPTH),
        .INIT_SORT(1)
    ) u_mips_pipeline (
        .clk(cpu_clk),
        .rst(rst),
        .out_if_pc(out_if_pc),
        .out_if_instruction(out_if_instruction),
        .out_id_instruction(out_id_instruction),
        .out_ex_alu_result(out_ex_alu_result),
        .out_mem_alu_result(out_mem_alu_result),
        .out_wb_write_data(out_wb_write_data),
        .out_wb_write_reg(out_wb_write_reg),
        .out_wb_reg_write(out_wb_reg_write),
        .out_stall(out_stall),
        .out_flush(out_flush),
        .out_forward_a(out_forward_a),
        .out_forward_b(out_forward_b),
        .dbg_reg_addr(dbg_reg_addr),
        .dbg_reg_data(dbg_reg_data),
        .dbg_mem_addr(dbg_mem_addr),
        .dbg_mem_data(dbg_mem_data),
        .dbg_v0(dbg_v0),
        .dbg_v1(dbg_v1),
        .dbg_v2(dbg_v2),
        .dbg_v3(dbg_v3),
        .dbg_v4(dbg_v4)
    );

    // =========================================================================
    // 4. Detector de Conclusão da Ordenação (Drenagem completa até WB no Halt)
    // =========================================================================
    reg       halt_seen;
    reg [1:0] halt_drain_cnt;
    reg       sort_done_reg;

    always @(posedge cpu_clk or posedge rst) begin
        if (rst) begin
            halt_seen      <= 1'b0;
            halt_drain_cnt <= 2'd0;
            sort_done_reg  <= 1'b0;
        end else if (!sort_done_reg) begin
            if (out_id_instruction == HALT_INSTR)
                halt_seen <= 1'b1;

            if (halt_seen || (out_id_instruction == HALT_INSTR)) begin
                if (halt_drain_cnt == 2'd2) begin
                    sort_done_reg <= 1'b1;
                end else begin
                    halt_drain_cnt <= halt_drain_cnt + 2'd1;
                end
            end
        end
    end

    assign sort_done = sort_done_reg;

    // =========================================================================
    // 5. Multiplexação dos 8 Displays de 7 Segmentos (HEX7..HEX0)
    // =========================================================================
    reg [31:0] hex_word;
    reg        hex2_blank;

    always @(*) begin
        hex2_blank = 1'b0;
        case (disp_mode)
            2'b00: begin
                // Painel simultâneo: v[0] v[1] v[2] v[3] v[4] _ PC[7:4] PC[3:0]
                hex_word   = {dbg_v0[3:0], dbg_v1[3:0], dbg_v2[3:0], dbg_v3[3:0],
                              dbg_v4[3:0], 4'h0, out_if_pc[7:4], out_if_pc[3:0]};
                hex2_blank = 1'b1;
            end
            2'b01: begin
                // Palavra de 32 bits da Memória de Dados: dmem[SW[5:0]]
                hex_word = dbg_mem_data;
            end
            2'b10: begin
                // Palavra de 32 bits do Banco de Registradores: rf[SW[4:0]]
                hex_word = dbg_reg_data;
            end
            2'b11: begin
                // Instrução em IF (SW[0]=0) ou Resultado em EX (SW[0]=1)
                hex_word = SW[0] ? out_ex_alu_result : out_if_instruction;
            end
            default: begin
                hex_word = 32'h0000_0000;
            end
        endcase
    end

    hex_7seg u_hex0 (.hex_in(hex_word[3:0]),   .blank(1'b0),       .seg_out(HEX0));
    hex_7seg u_hex1 (.hex_in(hex_word[7:4]),   .blank(1'b0),       .seg_out(HEX1));
    hex_7seg u_hex2 (.hex_in(hex_word[11:8]),  .blank(hex2_blank), .seg_out(HEX2));
    hex_7seg u_hex3 (.hex_in(hex_word[15:12]), .blank(1'b0),       .seg_out(HEX3));
    hex_7seg u_hex4 (.hex_in(hex_word[19:16]), .blank(1'b0),       .seg_out(HEX4));
    hex_7seg u_hex5 (.hex_in(hex_word[23:20]), .blank(1'b0),       .seg_out(HEX5));
    hex_7seg u_hex6 (.hex_in(hex_word[27:24]), .blank(1'b0),       .seg_out(HEX6));
    hex_7seg u_hex7 (.hex_in(hex_word[31:28]), .blank(1'b0),       .seg_out(HEX7));

    // =========================================================================
    // 6. Sinalização Visual nos LEDs Verdes (LEDG) e Vermelhos (LEDR)
    // =========================================================================
    assign LEDG[7] = sort_done;                        // Ordenação concluída (vetor ordenado!)
    assign LEDG[6] = run_enable & ~sort_done;          // Execução automática em andamento
    assign LEDG[5] = cpu_clk;                          // Pulso visual do clock da CPU
    assign LEDG[4] = out_wb_reg_write;                 // Escrita ativa no estágio WB
    assign LEDG[3] = (out_forward_b != 2'b00);         // Forwarding ativo no Operando B
    assign LEDG[2] = (out_forward_a != 2'b00);         // Forwarding ativo no Operando A
    assign LEDG[1] = out_flush;                        // Control Flush ativo (beq/bne/j/jal/jr)
    assign LEDG[0] = out_stall;                        // Load-Use Stall ativo (bolha inserida)
    assign LEDG[8] = rst;                              // Indicador de Reset pressionado

    assign LEDR[17:10] = out_if_pc[9:2];               // Índice da palavra atual do PC
    assign LEDR[9:5]   = dbg_reg_addr;                 // Endereço de registrador selecionado em SW[4:0]
    assign LEDR[4:0]   = out_wb_write_reg;             // Registrador destino atual no estágio WB

endmodule
