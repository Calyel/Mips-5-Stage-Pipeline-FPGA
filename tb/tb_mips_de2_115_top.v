`timescale 1ns / 1ps

// =============================================================================
// Testbench de Integracao do Top-Level da placa Terasic DE2-115
// Valida: Reset (KEY[0]), passo-a-passo (KEY[1]), execucao automatica (SW[17:16]),
//         deteccao de fim (LEDG[7]) e os 4 modos de exibicao (SW[15:14]) nos HEX.
// =============================================================================
module tb_mips_de2_115_top;

    reg         CLOCK_50;
    reg  [3:0]  KEY;
    reg  [17:0] SW;
    wire [17:0] LEDR;
    wire [8:0]  LEDG;
    wire [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, HEX6, HEX7;

    integer     k;
    integer     timeout;
    reg  [31:0] pc_before;

    mips_de2_115_top #(
        .SLOW_DIV_BITS(2)
    ) dut (
        .CLOCK_50(CLOCK_50),
        .KEY(KEY),
        .SW(SW),
        .LEDR(LEDR),
        .LEDG(LEDG),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3),
        .HEX4(HEX4), .HEX5(HEX5), .HEX6(HEX6), .HEX7(HEX7)
    );

    always #10 CLOCK_50 = ~CLOCK_50; // 50 MHz

    // Codificacao esperada dos displays (ativo em nivel baixo {g,f,e,d,c,b,a})
    function [6:0] seg;
        input [3:0] d;
        begin
            case (d)
                4'h0: seg = 7'b1000000; 4'h1: seg = 7'b1111001; 4'h2: seg = 7'b0100100; 4'h3: seg = 7'b0110000;
                4'h4: seg = 7'b0011001; 4'h5: seg = 7'b0010010; 4'h6: seg = 7'b0000010; 4'h7: seg = 7'b1111000;
                4'h8: seg = 7'b0000000; 4'h9: seg = 7'b0010000; 4'hA: seg = 7'b0001000; 4'hB: seg = 7'b0000011;
                4'hC: seg = 7'b1000110; 4'hD: seg = 7'b0100001; 4'hE: seg = 7'b0000110; default: seg = 7'b0001110;
            endcase
        end
    endfunction

    function hex_is;
        input [31:0] w;
        begin
            hex_is = (HEX7 == seg(w[31:28])) && (HEX6 == seg(w[27:24])) && (HEX5 == seg(w[23:20])) &&
                     (HEX4 == seg(w[19:16])) && (HEX3 == seg(w[15:12])) && (HEX2 == seg(w[11:8])) &&
                     (HEX1 == seg(w[7:4]))   && (HEX0 == seg(w[3:0]));
        end
    endfunction

    task press_step;
        begin
            KEY[1] = 1'b0;
            repeat (6) @(posedge CLOCK_50);
            KEY[1] = 1'b1;
            repeat (6) @(posedge CLOCK_50);
        end
    endtask

    initial begin
        $dumpfile("sim_tb_mips_de2_115_top.vcd");
        $dumpvars(0, tb_mips_de2_115_top);

        $display("=== INICIANDO TESTBENCH DO TOP-LEVEL DE2-115 ===");
        CLOCK_50 = 0;
        KEY      = 4'b1110;           // KEY[0] pressionado (reset)
        SW       = 18'd0;             // Pausado, modo de exibicao 00
        repeat (4) @(posedge CLOCK_50);
        #1;

        // 1. Reset: painel mostra v = 5 4 3 2 1, HEX2 apagado e PC = 00
        if (HEX7 == seg(5) && HEX6 == seg(4) && HEX5 == seg(3) && HEX4 == seg(2) && HEX3 == seg(1) &&
            HEX2 == 7'b1111111 && HEX1 == seg(0) && HEX0 == seg(0) && LEDG[8] == 1'b1)
            $display("[PASS] Reset (KEY[0]): HEX7..HEX3 = 5 4 3 2 1, HEX2 apagado, PC = 00, LEDG[8]=1.");
        else
            $display("[FAIL] Reset (KEY[0]): displays incorretos.");

        KEY[0] = 1'b1;
        repeat (4) @(posedge CLOCK_50);

        // 2. Modo pausado: sem KEY[1] o PC nao avanca
        pc_before = dut.out_if_pc;
        repeat (50) @(posedge CLOCK_50);
        if (dut.out_if_pc == pc_before)
            $display("[PASS] SW[17]=0 (pausado): PC estavel em 0x%h sem pulsos de KEY[1].", dut.out_if_pc);
        else
            $display("[FAIL] SW[17]=0: PC avancou indevidamente para 0x%h", dut.out_if_pc);

        // 3. Passo-a-passo: 3 cliques em KEY[1] -> PC = 0x0C
        press_step; press_step; press_step;
        #1;
        if (dut.out_if_pc == 32'h0000_000C && HEX1 == seg(0) && HEX0 == seg(4'hC))
            $display("[PASS] Passo-a-passo (KEY[1] x3): PC = 0x%h, HEX1..HEX0 = 0C.", dut.out_if_pc);
        else
            $display("[FAIL] Passo-a-passo: PC = 0x%h", dut.out_if_pc);

        // 4. Execucao automatica rapida ate a conclusao da ordenacao
        SW[17] = 1'b1; SW[16] = 1'b1;
        timeout = 0;
        while (!LEDG[7] && timeout < 20000) begin
            @(posedge CLOCK_50);
            timeout = timeout + 1;
        end
        repeat (10) @(posedge CLOCK_50);
        #1;
        if (LEDG[7] && LEDG[6] == 1'b0 &&
            HEX7 == seg(1) && HEX6 == seg(2) && HEX5 == seg(3) && HEX4 == seg(4) && HEX3 == seg(5))
            $display("[PASS] Execucao automatica: LEDG[7]=1 (sort_done), HEX7..HEX3 = 1 2 3 4 5, PC = 0x%h.",
                     dut.out_if_pc);
        else
            $display("[FAIL] Execucao automatica: sort_done=%b, v=[%0d %0d %0d %0d %0d]", LEDG[7],
                     dut.dbg_v0, dut.dbg_v1, dut.dbg_v2, dut.dbg_v3, dut.dbg_v4);

        // 5. Clock estacionado apos conclusao (estado congelado)
        pc_before = dut.out_if_pc;
        repeat (40) @(posedge CLOCK_50);
        if (dut.out_if_pc == pc_before && dut.u_mips_pipeline.rf.registers[5] == 32'd5)
            $display("[PASS] Clock estacionado apos halt: PC fixo em 0x%h, $a1 = 5 comitado.", dut.out_if_pc);
        else
            $display("[FAIL] Clock estacionado: PC 0x%h -> 0x%h, $a1=%0d", pc_before, dut.out_if_pc,
                     dut.u_mips_pipeline.rf.registers[5]);

        // 6. Modo 01: memoria de dados dmem[SW[5:0]] -> palavra 5 (n = 5)
        SW[15:14] = 2'b01; SW[5:0] = 6'd5;
        #1;
        if (hex_is(32'h0000_0005))
            $display("[PASS] Modo 01 (dmem[5]): HEX = 00000005.");
        else
            $display("[FAIL] Modo 01 (dmem[5]).");

        SW[5:0] = 6'd63;
        #1;
        if (hex_is(32'h0000_0010))
            $display("[PASS] Modo 01 (dmem[63] = $ra salvo na pilha): HEX = 00000010.");
        else
            $display("[FAIL] Modo 01 (dmem[63]).");

        // 7. Modo 10: banco de registradores rf[SW[4:0]] -> $sp (29)
        SW[15:14] = 2'b10; SW[5:0] = 6'd29;
        #1;
        if (hex_is(32'h0000_0100) && LEDR[9:5] == 5'd29)
            $display("[PASS] Modo 10 (rf[$sp]): HEX = 00000100, LEDR[9:5] = 29.");
        else
            $display("[FAIL] Modo 10 (rf[$sp]).");

        SW[5:0] = 6'd31;
        #1;
        if (hex_is(32'h0000_0010))
            $display("[PASS] Modo 10 (rf[$ra]): HEX = 00000010.");
        else
            $display("[FAIL] Modo 10 (rf[$ra]).");

        // 8. Modo 11: instrucao em IF (SW[0]=0)
        SW[15:14] = 2'b11; SW[5:0] = 6'd0;
        #1;
        if (hex_is(dut.out_if_instruction))
            $display("[PASS] Modo 11 (instrucao IF): HEX = %h.", dut.out_if_instruction);
        else
            $display("[FAIL] Modo 11 (instrucao IF).");

        // 9. Novo reset restaura o vetor original
        SW[15:14] = 2'b00;
        KEY[0] = 1'b0;
        repeat (3) @(posedge CLOCK_50);
        #1;
        if (HEX7 == seg(5) && HEX3 == seg(1) && LEDG[7] == 1'b0)
            $display("[PASS] Novo reset: vetor restaurado para 5 4 3 2 1 e sort_done limpo.");
        else
            $display("[FAIL] Novo reset.");
        KEY[0] = 1'b1;

        $display("=== FIM DO TESTBENCH DO TOP-LEVEL DE2-115 ===");
        $finish;
    end

endmodule
