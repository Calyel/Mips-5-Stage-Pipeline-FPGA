`timescale 1ns / 1ps

module tb_hex_7seg;

    reg  [3:0] hex_in;
    reg        blank;
    wire [6:0] seg_out;

    reg  [6:0] expected [0:15];
    integer    k;
    integer    errors;

    hex_7seg dut (
        .hex_in(hex_in),
        .blank(blank),
        .seg_out(seg_out)
    );

    initial begin
        $dumpfile("sim_tb_hex_7seg.vcd");
        $dumpvars(0, tb_hex_7seg);

        $display("=== INICIANDO TESTBENCH DO DECODIFICADOR HEX 7 SEGMENTOS ===");

        // Padroes ativos em nivel BAIXO {g,f,e,d,c,b,a}
        expected[0]  = 7'b1000000; expected[1]  = 7'b1111001;
        expected[2]  = 7'b0100100; expected[3]  = 7'b0110000;
        expected[4]  = 7'b0011001; expected[5]  = 7'b0010010;
        expected[6]  = 7'b0000010; expected[7]  = 7'b1111000;
        expected[8]  = 7'b0000000; expected[9]  = 7'b0010000;
        expected[10] = 7'b0001000; expected[11] = 7'b0000011;
        expected[12] = 7'b1000110; expected[13] = 7'b0100001;
        expected[14] = 7'b0000110; expected[15] = 7'b0001110;

        errors = 0;
        blank  = 1'b0;
        for (k = 0; k < 16; k = k + 1) begin
            hex_in = k[3:0];
            #5;
            if (seg_out !== expected[k]) begin
                errors = errors + 1;
                $display("[FAIL] Digito %h: obtido %b, esperado %b", hex_in, seg_out, expected[k]);
            end
        end
        if (errors == 0)
            $display("[PASS] Digitos 0..F decodificados corretamente (ativo em nivel baixo).");

        blank  = 1'b1;
        hex_in = 4'h8;
        #5;
        if (seg_out == 7'b1111111)
            $display("[PASS] Blank=1: display apagado (7'b1111111).");
        else
            $display("[FAIL] Blank=1: obtido %b", seg_out);

        $display("=== FIM DO TESTBENCH DO DECODIFICADOR HEX 7 SEGMENTOS ===");
        $finish;
    end

endmodule
