`timescale 1ns / 1ps

module tb_data_memory;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 32;
    parameter MEM_DEPTH  = 256;

    reg                   clk;
    reg                   rst;
    reg                   sort_we;
    reg  [ADDR_WIDTH-1:0] dbg_mem_addr;
    wire [DATA_WIDTH-1:0] dbg_mem_data, dbg_v0, dbg_v1, dbg_v2, dbg_v3, dbg_v4;
    wire [DATA_WIDTH-1:0] s_read_data, s_dbg_mem_data, s_v0, s_v1, s_v2, s_v3, s_v4;
    reg                   mem_read;
    reg                   mem_write;
    reg  [ADDR_WIDTH-1:0] address;
    reg  [DATA_WIDTH-1:0] write_data;
    wire [DATA_WIDTH-1:0] read_data;

    data_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data),
        .dbg_mem_addr(dbg_mem_addr),
        .dbg_mem_data(dbg_mem_data),
        .dbg_v0(dbg_v0), .dbg_v1(dbg_v1), .dbg_v2(dbg_v2), .dbg_v3(dbg_v3), .dbg_v4(dbg_v4)
    );

    // Instancia com vetor do Bubble Sort pre-carregado (INIT_SORT = 1)
    data_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(64),
        .INIT_SORT(1)
    ) dut_sort (
        .clk(clk),
        .rst(rst),
        .mem_read(mem_read),
        .mem_write(sort_we),
        .address(address),
        .write_data(write_data),
        .read_data(s_read_data),
        .dbg_mem_addr(dbg_mem_addr),
        .dbg_mem_data(s_dbg_mem_data),
        .dbg_v0(s_v0), .dbg_v1(s_v1), .dbg_v2(s_v2), .dbg_v3(s_v3), .dbg_v4(s_v4)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_data_memory.vcd");
        $dumpvars(0, tb_data_memory);

        $display("=== INICIANDO TESTBENCH DA MEMORIA DE DADOS ===");
        clk = 0;
        rst = 0;
        sort_we = 0;
        dbg_mem_addr = 0;
        mem_read = 0;
        mem_write = 0;
        address = 0;
        write_data = 0;
        #10;

        // 1. Escrita no endereço 0x00000008 (palavra 2)
        @(negedge clk);
        address    = 32'h0000_0008;
        write_data = 32'hCAFE_BABE;
        mem_write  = 1'b1;
        @(posedge clk);
        #2;

        // 2. Leitura habilitada (mem_read = 1) no endereço 0x00000008
        mem_write = 1'b0;
        mem_read  = 1'b1;
        #5;
        if (read_data == 32'hCAFE_BABE)
            $display("[PASS] Escrita e Leitura (0x08): Dado lido = %h", read_data);
        else
            $display("[FAIL] Escrita e Leitura (0x08): Esperado CAFEBABE, obteve %h", read_data);

        // 3. Bloqueio de leitura quando mem_read = 0
        mem_read = 1'b0;
        #5;
        if (read_data == 32'h0000_0000)
            $display("[PASS] MemRead Inativo: Saida mantida em 0x00000000.");
        else
            $display("[FAIL] MemRead Inativo: Esperado 0, obteve %h", read_data);

        // 4. Preservação de memória com mem_write = 0
        @(negedge clk);
        address    = 32'h0000_0008;
        write_data = 32'hDEAD_BEEF;
        mem_write  = 1'b0;
        @(posedge clk);
        #2;
        mem_read = 1'b1;
        #5;
        if (read_data == 32'hCAFE_BABE)
            $display("[PASS] MemWrite Inativo: Valor original %h preservado.", read_data);
        else
            $display("[FAIL] MemWrite Inativo: Dado corrompido para %h!", read_data);

        // 5. Porta de depuracao
        dbg_mem_addr = 32'h0000_0008;
        #2;
        if (dbg_mem_data == 32'hCAFE_BABE)
            $display("[PASS] Porta de Depuracao: dmem[0x08] = %h", dbg_mem_data);
        else
            $display("[FAIL] Porta de Depuracao: obtido %h", dbg_mem_data);

        // 6. Vetor inicial do sort (INIT_SORT=1): v = {5,4,3,2,1}, n = 5
        dbg_mem_addr = 32'h0000_0014;
        #2;
        if (s_v0 == 5 && s_v1 == 4 && s_v2 == 3 && s_v3 == 2 && s_v4 == 1 && s_dbg_mem_data == 5)
            $display("[PASS] INIT_SORT: v = [%0d %0d %0d %0d %0d], n = %0d", s_v0, s_v1, s_v2, s_v3, s_v4, s_dbg_mem_data);
        else
            $display("[FAIL] INIT_SORT: v = [%0d %0d %0d %0d %0d], n = %0d", s_v0, s_v1, s_v2, s_v3, s_v4, s_dbg_mem_data);

        // 7. Reset assincrono restaura o vetor (sobrescreve v[0] antes)
        @(negedge clk);
        address = 32'h0; write_data = 32'd99; sort_we = 1'b1; mem_read = 1'b0;
        @(posedge clk); #1; sort_we = 1'b0;
        if (s_v0 != 99)
            $display("[FAIL] Escrita em v[0] nao ocorreu (v0=%0d)", s_v0);
        rst = 1; #2; rst = 0; #2;
        if (s_v0 == 5 && s_v4 == 1 && dbg_v0 == 0 && dut.mem[2] == 0)
            $display("[PASS] Reset Assincrono: vetor restaurado para [5 4 3 2 1] e memoria padrao zerada.");
        else
            $display("[FAIL] Reset Assincrono: v0=%0d v4=%0d", s_v0, s_v4);

        $display("=== FIM DO TESTBENCH DA MEMORIA DE DADOS ===");
        $finish;
    end

endmodule
