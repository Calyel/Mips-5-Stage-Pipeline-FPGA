`timescale 1ns / 1ps

module tb_mips_monociclo;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 32;

    reg                   clk;
    reg                   rst;
    wire [ADDR_WIDTH-1:0] out_pc;
    wire [DATA_WIDTH-1:0] out_alu_result;
    wire [DATA_WIDTH-1:0] out_instruction;

    // Instanciação do Processador MIPS Monociclo com suporte a Jump
    mips_monociclo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .out_pc(out_pc),
        .out_alu_result(out_alu_result),
        .out_instruction(out_instruction)
    );

    // Clock de período 20 ns (borda de subida em 20, 40, 60, 80, 100 ns)
    always #10 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_mips_monociclo.vcd");
        $dumpvars(0, tb_mips_monociclo);

        $display("=== INICIANDO TESTBENCH INTEGRADO DO MIPS MONOCICLO COM JUMP ===");
        clk = 0;
        rst = 1;

        // Mantém reset até 25 ns -> PC = 0x00000000 durante [20 ns, 40 ns)
        #25;
        rst = 0;

        // 1. Ciclo 1 (t = 30 ns): PC = 0x00000000 -> add $t1, $zero, $zero (0x00004820)
        #5;
        if (out_pc == 32'h0000_0000 && out_instruction == 32'h0000_4820)
            $display("[PASS] t=%0dns: PC=%h | Inst=%h (add $t1, $zero, $zero)", $time, out_pc, out_instruction);
        else
            $display("[FAIL] t=%0dns: Esperado PC=0x00, obteve PC=%h, Inst=%h", $time, out_pc, out_instruction);

        // 2. Ciclo 2 (borda em 40 ns, leitura em 50 ns): PC = 0x00000004 -> add $t2, $zero, $zero (0x00005020)
        #20;
        if (out_pc == 32'h0000_0004 && out_instruction == 32'h0000_5020)
            $display("[PASS] t=%0dns: PC=%h | Inst=%h (add $t2, $zero, $zero)", $time, out_pc, out_instruction);
        else
            $display("[FAIL] t=%0dns: Esperado PC=0x04, obteve PC=%h, Inst=%h", $time, out_pc, out_instruction);

        // 3. Ciclo 3 (borda em 60 ns, leitura em 70 ns): PC = 0x00000008 -> j 0x10 (0x08000004)
        #20;
        if (out_pc == 32'h0000_0008 && out_instruction == 32'h0800_0004)
            $display("[PASS] t=%0dns: PC=%h | Inst=%h (j 0x00000010 detectado)", $time, out_pc, out_instruction);
        else
            $display("[FAIL] t=%0dns: Esperado PC=0x08 e Inst=08000004, obteve PC=%h, Inst=%h", $time, out_pc, out_instruction);

        // 4. Ciclo 4 (borda em 80 ns, leitura em 90 ns):
        // O PC deve saltar diretamente para 0x00000010, ignorando 0x0000000C!
        #20;
        if (out_pc == 32'h0000_0010 && out_instruction == 32'h0000_6020)
            $display("[PASS] t=%0dns: Salto executado! PC=%h (0x0C ignorado) | Inst=%h", $time, out_pc, out_instruction);
        else
            $display("[FAIL] t=%0dns: Falha no Jump! Esperado PC=0x10, obteve PC=%h, Inst=%h", $time, out_pc, out_instruction);

        // 5. Ciclo 5 (borda em 100 ns, leitura em 110 ns): Retomada sequencial em PC = 0x00000014
        #20;
        if (out_pc == 32'h0000_0014)
            $display("[PASS] t=%0dns: Retomada sequencial apos Jump confirmada (PC=%h)", $time, out_pc);
        else
            $display("[FAIL] t=%0dns: Esperado PC=0x14, obteve PC=%h", $time, out_pc);

        #10;
        $display("=== FIM DO TESTBENCH INTEGRADO DO MIPS MONOCICLO ===");
        $finish;
    end

endmodule
