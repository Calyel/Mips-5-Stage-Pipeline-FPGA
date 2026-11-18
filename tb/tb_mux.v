`timescale 1ns / 1ps

module tb_mux;

    parameter DATA_WIDTH = 32;

    reg  [DATA_WIDTH-1:0] in0;
    reg  [DATA_WIDTH-1:0] in1;
    reg                   sel;
    wire [DATA_WIDTH-1:0] out;

    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .in0(in0),
        .in1(in1),
        .sel(sel),
        .out(out)
    );

    initial begin
        $dumpfile("sim_tb_mux.vcd");
        $dumpvars(0, tb_mux);

        $display("=== INICIANDO TESTBENCH DO MULTIPLEXADOR 2:1 ===");
        in0 = 32'h1111_2222;
        in1 = 32'h3333_4444;

        sel = 1'b0;
        #10;
        if (out == 32'h1111_2222)
            $display("[PASS] sel=0: out = %h (in0)", out);
        else
            $display("[FAIL] sel=0: obteve %h", out);

        sel = 1'b1;
        #10;
        if (out == 32'h3333_4444)
            $display("[PASS] sel=1: out = %h (in1)", out);
        else
            $display("[FAIL] sel=1: obteve %h", out);

        $display("=== FIM DO TESTBENCH DO MULTIPLEXADOR 2:1 ===");
        $finish;
    end

endmodule
