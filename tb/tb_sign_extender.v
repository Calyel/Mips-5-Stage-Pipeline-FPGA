`timescale 1ns / 1ps

module tb_sign_extender;

    parameter IN_WIDTH  = 16;
    parameter OUT_WIDTH = 32;

    reg  [IN_WIDTH-1:0]  in;
    wire [OUT_WIDTH-1:0] out;

    sign_extender #(
        .IN_WIDTH(IN_WIDTH),
        .OUT_WIDTH(OUT_WIDTH)
    ) dut (
        .in(in),
        .out(out)
    );

    initial begin
        $dumpfile("sim_tb_sign_extender.vcd");
        $dumpvars(0, tb_sign_extender);

        $display("=== INICIANDO TESTBENCH DO EXTENSOR DE SINAL ===");

        // 1. Número positivo (0x0014 -> 0x00000014)
        in = 16'h0014;
        #10;
        if (out == 32'h0000_0014)
            $display("[PASS] Positivo (0x0014): out = %h", out);
        else
            $display("[FAIL] Positivo: obteve %h", out);

        // 2. Número negativo (-20 = 0xFFEC -> 0xFFFFFFEC)
        in = 16'hFFEC;
        #10;
        if (out == 32'hFFFF_FFEC)
            $display("[PASS] Negativo (0xFFEC): out = %h", out);
        else
            $display("[FAIL] Negativo: obteve %h", out);

        $display("=== FIM DO TESTBENCH DO EXTENSOR DE SINAL ===");
        $finish;
    end

endmodule
