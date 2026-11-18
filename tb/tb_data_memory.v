`timescale 1ns / 1ps

module tb_data_memory;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 32;
    parameter MEM_DEPTH  = 256;

    reg                   clk;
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
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_data_memory.vcd");
        $dumpvars(0, tb_data_memory);

        $display("=== INICIANDO TESTBENCH DA MEMORIA DE DADOS ===");
        clk = 0;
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

        $display("=== FIM DO TESTBENCH DA MEMORIA DE DADOS ===");
        $finish;
    end

endmodule
