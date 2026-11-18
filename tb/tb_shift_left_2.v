`timescale 1ns / 1ps

module tb_shift_left_2;

    parameter DATA_WIDTH   = 32;
    parameter SHIFT_AMOUNT = 2;

    reg  [DATA_WIDTH-1:0] in;
    wire [DATA_WIDTH-1:0] out;

    shift_left_2 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SHIFT_AMOUNT(SHIFT_AMOUNT)
    ) dut (
        .in(in),
        .out(out)
    );

    initial begin
        $dumpfile("sim_tb_shift_left_2.vcd");
        $dumpvars(0, tb_shift_left_2);

        $display("=== INICIANDO TESTBENCH DO SHIFT LEFT 2 ===");

        in = 32'h0000_0004;
        #10;
        if (out == 32'h0000_0010)
            $display("[PASS] Deslocamento (4 << 2): out = %h (16 bytes)", out);
        else
            $display("[FAIL] Deslocamento: obteve %h", out);

        $display("=== FIM DO TESTBENCH DO SHIFT LEFT 2 ===");
        $finish;
    end

endmodule
