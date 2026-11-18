`timescale 1ns / 1ps

module tb_instruction_memory;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 32;
    parameter MEM_DEPTH  = 256;

    reg  [ADDR_WIDTH-1:0] address;
    wire [DATA_WIDTH-1:0] instruction;

    instruction_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH)
    ) dut (
        .address(address),
        .instruction(instruction)
    );

    initial begin
        $dumpfile("sim_tb_instruction_memory.vcd");
        $dumpvars(0, tb_instruction_memory);

        $display("=== INICIANDO TESTBENCH DA MEMORIA DE INSTRUCOES ===");

        // 1. Leitura em PC = 0x00000000 (mem[0])
        address = 32'h0000_0000;
        #10;
        if (instruction == 32'h00004820)
            $display("[PASS] PC=0x00: Instrucao = %h (add $t1, $zero, $zero)", instruction);
        else
            $display("[FAIL] PC=0x00: Esperado 00004820, obteve %h", instruction);

        // 2. Leitura em PC = 0x00000004 (mem[1])
        address = 32'h0000_0004;
        #10;
        if (instruction == 32'h00005020)
            $display("[PASS] PC=0x04: Instrucao = %h (add $t2, $zero, $zero)", instruction);
        else
            $display("[FAIL] PC=0x04: Esperado 00005020, obteve %h", instruction);

        // 3. Leitura da instrução de salto em PC = 0x00000008 (mem[2])
        address = 32'h0000_0008;
        #10;
        if (instruction == 32'h08000004)
            $display("[PASS] PC=0x08: Instrucao = %h (j 0x00000010)", instruction);
        else
            $display("[FAIL] PC=0x08: Esperado 08000004, obteve %h", instruction);

        // 4. Leitura do alvo do salto em PC = 0x00000010 (mem[4])
        address = 32'h0000_0010;
        #10;
        if (instruction == 32'h00006020)
            $display("[PASS] PC=0x10: Instrucao = %h (add $t4, $zero, $zero)", instruction);
        else
            $display("[FAIL] PC=0x10: Esperado 00006020, obteve %h", instruction);

        $display("=== FIM DO TESTBENCH DA MEMORIA DE INSTRUCOES ===");
        $finish;
    end

endmodule
