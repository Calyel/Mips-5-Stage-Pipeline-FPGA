`timescale 1ns / 1ps

module tb_mux3;

    parameter DATA_WIDTH = 32;
    parameter SEL_WIDTH  = 2;

    reg  [DATA_WIDTH-1:0] in0, in1, in2;
    reg  [SEL_WIDTH-1:0]  sel;
    wire [DATA_WIDTH-1:0] out;

    mux3 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SEL_WIDTH(SEL_WIDTH)
    ) dut (
        .in0(in0),
        .in1(in1),
        .in2(in2),
        .sel(sel),
        .out(out)
    );

    initial begin
        $dumpfile("sim_tb_mux3.vcd");
        $dumpvars(0, tb_mux3);

        $display("=== INICIANDO TESTBENCH DO MULTIPLEXADOR 3:1 (MUX3) ===");
        in0 = 32'hAAAA_0000;
        in1 = 32'hBBBB_1111;
        in2 = 32'hCCCC_2222;

        sel = 2'b00; #10;
        if (out == 32'hAAAA_0000)
            $display("[PASS] sel=00 (ID/EX): out = %h", out);
        else
            $display("[FAIL] sel=00: obteve %h", out);

        sel = 2'b01; #10;
        if (out == 32'hBBBB_1111)
            $display("[PASS] sel=01 (MEM/WB): out = %h", out);
        else
            $display("[FAIL] sel=01: obteve %h", out);

        sel = 2'b10; #10;
        if (out == 32'hCCCC_2222)
            $display("[PASS] sel=10 (EX/MEM): out = %h", out);
        else
            $display("[FAIL] sel=10: obteve %h", out);

        $display("=== FIM DO TESTBENCH DO MULTIPLEXADOR 3:1 ===");
        $finish;
    end

endmodule
