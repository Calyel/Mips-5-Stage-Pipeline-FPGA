`timescale 1ns / 1ps

module tb_pc;

    parameter ADDR_WIDTH = 32;

    reg                   clk;
    reg                   rst;
    reg  [ADDR_WIDTH-1:0] pc_next;
    wire [ADDR_WIDTH-1:0] pc_out;

    pc #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .pc_next(pc_next),
        .pc_out(pc_out)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_pc.vcd");
        $dumpvars(0, tb_pc);

        $display("=== INICIANDO TESTBENCH DO PROGRAM COUNTER (PC) ===");
        clk = 0;
        rst = 1;
        pc_next = 32'h0000_0004;
        #12;

        if (pc_out == 32'h0000_0000)
            $display("[PASS] Reset Assincrono: PC inicializado em %h", pc_out);
        else
            $display("[FAIL] Reset Assincrono: Obteve %h", pc_out);

        rst = 0;
        @(posedge clk);
        #2;
        if (pc_out == 32'h0000_0004)
            $display("[PASS] Atualizacao Sequencial: PC = %h", pc_out);
        else
            $display("[FAIL] Atualizacao Sequencial: Obteve %h", pc_out);

        pc_next = 32'h0000_0010;
        @(posedge clk);
        #2;
        if (pc_out == 32'h0000_0010)
            $display("[PASS] Atualizacao de Salto (Jump): PC = %h", pc_out);
        else
            $display("[FAIL] Atualizacao de Salto (Jump): Obteve %h", pc_out);

        $display("=== FIM DO TESTBENCH DO PROGRAM COUNTER (PC) ===");
        $finish;
    end

endmodule
