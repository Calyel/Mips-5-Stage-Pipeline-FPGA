`timescale 1ns / 1ps

module tb_forwarding_unit;

    parameter REG_ADDR_WIDTH = 5;
    parameter FWD_WIDTH      = 2;

    reg  [REG_ADDR_WIDTH-1:0] ex_rs, ex_rt;
    reg  [REG_ADDR_WIDTH-1:0] mem_write_reg, wb_write_reg;
    reg                       mem_reg_write, wb_reg_write;
    wire [FWD_WIDTH-1:0]      forward_a, forward_b;

    forwarding_unit #(
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .FWD_WIDTH(FWD_WIDTH)
    ) dut (
        .ex_rs(ex_rs),
        .ex_rt(ex_rt),
        .mem_write_reg(mem_write_reg),
        .mem_reg_write(mem_reg_write),
        .wb_write_reg(wb_write_reg),
        .wb_reg_write(wb_reg_write),
        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    initial begin
        $dumpfile("sim_tb_forwarding_unit.vcd");
        $dumpvars(0, tb_forwarding_unit);

        $display("=== INICIANDO TESTBENCH DA UNIDADE DE FORWARDING ===");

        // 1. Sem conflito de dados
        ex_rs = 5'd8; ex_rt = 5'd9;
        mem_write_reg = 5'd10; mem_reg_write = 1;
        wb_write_reg  = 5'd11; wb_reg_write  = 1;
        #10;
        if (forward_a == 2'b00 && forward_b == 2'b00)
            $display("[PASS] Sem Hazard: forward_a=%b, forward_b=%b", forward_a, forward_b);
        else
            $display("[FAIL] Sem Hazard: obteve %b, %b", forward_a, forward_b);

        // 2. Hazard EX/MEM no operando A e Hazard MEM/WB no operando B
        ex_rs = 5'd10; ex_rt = 5'd11;
        mem_write_reg = 5'd10; mem_reg_write = 1;
        wb_write_reg  = 5'd11; wb_reg_write  = 1;
        #10;
        if (forward_a == 2'b10 && forward_b == 2'b01)
            $display("[PASS] Forwarding EX/MEM (A=10) e MEM/WB (B=01): forward_a=%b, forward_b=%b",
                     forward_a, forward_b);
        else
            $display("[FAIL] Forwarding EX/MEM e MEM/WB: obteve %b, %b", forward_a, forward_b);

        // 3. Prioridade em Duplo Conflito (EX/MEM e MEM/WB escrevem em $8 -> EX/MEM vence = 10)
        ex_rs = 5'd8; ex_rt = 5'd9;
        mem_write_reg = 5'd8; mem_reg_write = 1;
        wb_write_reg  = 5'd8; wb_reg_write  = 1;
        #10;
        if (forward_a == 2'b10)
            $display("[PASS] Prioridade Duplo Hazard (EX/MEM sobre MEM/WB): forward_a=%b", forward_a);
        else
            $display("[FAIL] Prioridade Duplo Hazard: obteve %b", forward_a);

        // 4. Imunidade do registrador $zero ($0 nunca deve ser encaminhado)
        ex_rs = 5'd0; ex_rt = 5'd0;
        mem_write_reg = 5'd0; mem_reg_write = 1;
        wb_write_reg  = 5'd0; wb_reg_write  = 1;
        #10;
        if (forward_a == 2'b00 && forward_b == 2'b00)
            $display("[PASS] Imunidade do $zero: Nenhum encaminhamento indevido para $0.");
        else
            $display("[FAIL] Imunidade do $zero: Encaminhamento ativado para $0!");

        $display("=== FIM DO TESTBENCH DA UNIDADE DE FORWARDING ===");
        $finish;
    end

endmodule
