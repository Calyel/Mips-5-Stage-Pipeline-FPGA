`timescale 1ns / 1ps

module tb_hazard_detection_unit;

    parameter REG_ADDR_WIDTH = 5;

    reg  [REG_ADDR_WIDTH-1:0] id_rs, id_rt, ex_rt;
    reg                       ex_mem_read, branch_taken, id_jump, ex_jr;
    wire                      pc_stall, if_id_stall, if_id_flush, id_ex_flush, ex_mem_flush;

    hazard_detection_unit #(
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) dut (
        .id_rs(id_rs),
        .id_rt(id_rt),
        .ex_rt(ex_rt),
        .ex_mem_read(ex_mem_read),
        .branch_taken(branch_taken),
        .ex_jr(ex_jr),
        .id_jump(id_jump),
        .pc_stall(pc_stall),
        .if_id_stall(if_id_stall),
        .if_id_flush(if_id_flush),
        .id_ex_flush(id_ex_flush),
        .ex_mem_flush(ex_mem_flush)
    );

    initial begin
        $dumpfile("sim_tb_hazard_detection_unit.vcd");
        $dumpvars(0, tb_hazard_detection_unit);

        $display("=== INICIANDO TESTBENCH DA UNIDADE DE DETECCAO DE HAZARDS ===");

        // 1. Fluxo normal sem conflitos
        id_rs = 5'd8; id_rt = 5'd9; ex_rt = 5'd10;
        ex_mem_read = 0; branch_taken = 0; id_jump = 0; ex_jr = 0;
        #10;
        if (!pc_stall && !if_id_stall && !if_id_flush && !id_ex_flush && !ex_mem_flush)
            $display("[PASS] Fluxo Normal: Nenhum stall ou flush ativo.");
        else
            $display("[FAIL] Fluxo Normal: Sinais indevidamente ativos!");

        // 2. Conflito de dados Load-Use (lw em EX escreve em $12 e instrução em ID lê $12)
        id_rs = 5'd12; id_rt = 5'd8; ex_rt = 5'd12;
        ex_mem_read = 1; branch_taken = 0; id_jump = 0;
        #10;
        if (pc_stall == 1 && if_id_stall == 1 && id_ex_flush == 1 && if_id_flush == 0)
            $display("[PASS] Load-Use Hazard: pc_stall=%b, if_id_stall=%b, id_ex_flush=%b",
                     pc_stall, if_id_stall, id_ex_flush);
        else
            $display("[FAIL] Load-Use Hazard: Sinais incorretos!");

        // 3. Salto incondicional (j) no estágio ID
        ex_mem_read = 0; id_jump = 1; branch_taken = 0;
        #10;
        if (if_id_flush == 1 && pc_stall == 0 && id_ex_flush == 0)
            $display("[PASS] Jump Hazard (ID): if_id_flush=%b ativado para descartar PC+4.", if_id_flush);
        else
            $display("[FAIL] Jump Hazard (ID): Sinais incorretos!");

        // 4. Desvio condicional tomado (beq no estágio MEM)
        id_jump = 0; branch_taken = 1;
        #10;
        if (if_id_flush == 1 && id_ex_flush == 1 && ex_mem_flush == 1 && pc_stall == 0)
            $display("[PASS] Branch Taken Hazard: Flush completo nos estagios IF/ID, ID/EX e EX/MEM.");
        else
            $display("[FAIL] Branch Taken Hazard: Sinais incorretos!");

        // 5. Jump Register (jr) resolvido em EX
        branch_taken = 0; id_jump = 0; ex_jr = 1;
        #10;
        if (if_id_flush == 1 && id_ex_flush == 1 && ex_mem_flush == 0 && pc_stall == 0)
            $display("[PASS] JR Hazard (EX): Flush de IF/ID e ID/EX, sem stall.");
        else
            $display("[FAIL] JR Hazard (EX): Sinais incorretos!");

        // 6. jr em EX tem prioridade sobre Load-Use em ID (instrução em ID será descartada)
        ex_jr = 1; ex_mem_read = 1; id_rs = 5'd12; ex_rt = 5'd12;
        #10;
        if (pc_stall == 0 && if_id_flush == 1 && id_ex_flush == 1)
            $display("[PASS] Prioridade JR > Load-Use: sem stall, flush aplicado.");
        else
            $display("[FAIL] Prioridade JR > Load-Use: Sinais incorretos!");

        // 7. Load-Use NAO e disparado por instrucao Tipo-J (jal) em ID
        ex_jr = 0; id_jump = 1; ex_mem_read = 1; id_rs = 5'd12; ex_rt = 5'd12;
        #10;
        if (pc_stall == 0 && if_id_flush == 1 && id_ex_flush == 0)
            $display("[PASS] jal em ID com lw em EX: sem falso Load-Use, apenas flush de IF/ID.");
        else
            $display("[FAIL] jal em ID com lw em EX: Sinais incorretos!");

        $display("=== FIM DO TESTBENCH DA UNIDADE DE DETECCAO DE HAZARDS ===");
        $finish;
    end

endmodule
