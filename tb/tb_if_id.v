`timescale 1ns / 1ps

module tb_if_id;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 32;

    reg                   clk;
    reg                   rst;
    reg                   stall;
    reg                   flush;
    reg  [ADDR_WIDTH-1:0] if_pc_plus4;
    reg  [DATA_WIDTH-1:0] if_instruction;
    wire [ADDR_WIDTH-1:0] id_pc_plus4;
    wire [DATA_WIDTH-1:0] id_instruction;

    if_id #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .flush(flush),
        .if_pc_plus4(if_pc_plus4),
        .if_instruction(if_instruction),
        .id_pc_plus4(id_pc_plus4),
        .id_instruction(id_instruction)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_if_id.vcd");
        $dumpvars(0, tb_if_id);

        $display("=== INICIANDO TESTBENCH DO REGISTRADOR IF/ID ===");
        clk = 0;
        rst = 1;
        stall = 0;
        flush = 0;
        if_pc_plus4 = 32'h0000_0004;
        if_instruction = 32'h0000_4820;
        #12;

        // 1. Verificação de Reset
        if (id_pc_plus4 == 32'h0 && id_instruction == 32'h0)
            $display("[PASS] Reset Assincrono: Saidas zeradas com sucesso.");
        else
            $display("[FAIL] Reset Assincrono: Saidas nao zeradas!");

        // 2. Propagação normal (stall=0, flush=0)
        rst = 0;
        @(posedge clk);
        #2;
        if (id_pc_plus4 == 32'h0000_0004 && id_instruction == 32'h0000_4820)
            $display("[PASS] Propagacao Normal: PC+4=%h, Inst=%h", id_pc_plus4, id_instruction);
        else
            $display("[FAIL] Propagacao Normal: Valores incorretos!");

        // 3. Teste de Stall (congelamento de estado)
        stall = 1;
        if_pc_plus4 = 32'h0000_0008;
        if_instruction = 32'h0000_5020;
        @(posedge clk);
        #2;
        if (id_pc_plus4 == 32'h0000_0004 && id_instruction == 32'h0000_4820)
            $display("[PASS] Stall Ativo: Valores anteriores preservados (%h, %h)", id_pc_plus4, id_instruction);
        else
            $display("[FAIL] Stall Ativo: Registrador nao manteve o valor!");

        // 4. Teste de Flush (descarte / inserção de NOP)
        stall = 0;
        flush = 1;
        @(posedge clk);
        #2;
        if (id_pc_plus4 == 32'h0000_0000 && id_instruction == 32'h0000_0000)
            $display("[PASS] Flush Sincrono: Instrucao descartada (NOP=0x00000000).");
        else
            $display("[FAIL] Flush Sincrono: Saidas nao foram limpas!");

        $display("=== FIM DO TESTBENCH DO REGISTRADOR IF/ID ===");
        $finish;
    end

endmodule
