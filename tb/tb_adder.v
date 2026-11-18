`timescale 1ns / 1ps

module tb_adder;

    parameter DATA_WIDTH = 32;

    reg  [DATA_WIDTH-1:0] a;
    reg  [DATA_WIDTH-1:0] b;
    wire [DATA_WIDTH-1:0] y;

    adder #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .a(a),
        .b(b),
        .y(y)
    );

    initial begin
        $dumpfile("sim_tb_adder.vcd");
        $dumpvars(0, tb_adder);

        $display("=== INICIANDO TESTBENCH DO SOMADOR (ADDER) ===");

        // 1. Incremento de PC + 4
        a = 32'h0000_0008; b = 32'd4;
        #10;
        if (y == 32'h0000_000C)
            $display("[PASS] Soma PC+4: 0x08 + 4 = %h", y);
        else
            $display("[FAIL] Soma PC+4: obteve %h", y);

        // 2. Cálculo de Branch com deslocamento negativo
        a = 32'h0000_0020; b = -32'd16;
        #10;
        if (y == 32'h0000_0010)
            $display("[PASS] Soma Branch Negativo: 0x20 + (-16) = %h", y);
        else
            $display("[FAIL] Soma Branch Negativo: obteve %h", y);

        $display("=== FIM DO TESTBENCH DO SOMADOR (ADDER) ===");
        $finish;
    end

endmodule
