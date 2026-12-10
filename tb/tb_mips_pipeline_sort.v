`timescale 1ns / 1ps

// =============================================================================
// Testbench de Verificacao da 4a Entrega
// Execucao completa de sort/swap (Bubble Sort) no MIPS Pipeline de 5 estagios
//   v[] = {5,4,3,2,1}  ->  {1,2,3,4,5}
// Mapeamento obrigatorio: v em $a0, n em $a1, i em $s0, j em $s1, $sp e $ra
// =============================================================================
module tb_mips_pipeline_sort;

    parameter DATA_WIDTH     = 32;
    parameter ADDR_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;
    parameter FWD_WIDTH      = 2;
    parameter MAX_CYCLES     = 2000;
    parameter [DATA_WIDTH-1:0] HALT_INSTR = 32'h0800_0006; // halt: j 0x18
    parameter [ADDR_WIDTH-1:0] SWAP_PC    = 32'h0000_001C;

    reg                       clk;
    reg                       rst;
    wire [ADDR_WIDTH-1:0]     out_if_pc;
    wire [DATA_WIDTH-1:0]     out_if_instruction;
    wire [DATA_WIDTH-1:0]     out_id_instruction;
    wire [DATA_WIDTH-1:0]     out_ex_alu_result;
    wire [DATA_WIDTH-1:0]     out_mem_alu_result;
    wire [DATA_WIDTH-1:0]     out_wb_write_data;
    wire [REG_ADDR_WIDTH-1:0] out_wb_write_reg;
    wire                      out_wb_reg_write;
    wire                      out_stall;
    wire                      out_flush;
    wire [FWD_WIDTH-1:0]      out_forward_a;
    wire [FWD_WIDTH-1:0]      out_forward_b;

    reg  [REG_ADDR_WIDTH-1:0] dbg_reg_addr;
    wire [DATA_WIDTH-1:0]     dbg_reg_data;
    reg  [ADDR_WIDTH-1:0]     dbg_mem_addr;
    wire [DATA_WIDTH-1:0]     dbg_mem_data;
    wire [DATA_WIDTH-1:0]     v0, v1, v2, v3, v4;

    // Espelhos dos registradores do mapeamento obrigatorio (para formas de onda no ModelSim)
    wire [DATA_WIDTH-1:0] reg_a0_v = dut.rf.registers[4];
    wire [DATA_WIDTH-1:0] reg_a1_n = dut.rf.registers[5];
    wire [DATA_WIDTH-1:0] reg_s0_i = dut.rf.registers[16];
    wire [DATA_WIDTH-1:0] reg_s1_j = dut.rf.registers[17];
    wire [DATA_WIDTH-1:0] reg_sp   = dut.rf.registers[29];
    wire [DATA_WIDTH-1:0] reg_ra   = dut.rf.registers[31];
    wire                  sig_jal       = dut.ex_jal;
    wire                  sig_jr        = dut.ex_is_jr;
    wire                  sig_bne_taken = dut.mem_pc_src_branch & dut.mem_branch_ne;

    // Contadores de auditoria
    integer cycles;
    integer ex_mem_fwd_cnt, mem_wb_fwd_cnt, stall_cnt, flush_cnt;
    integer jal_cnt, jr_cnt, bne_taken_cnt, beq_taken_cnt, swap_calls;
    integer drain;
    reg     halted;
    reg     ordered_ok;

    mips_pipeline #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .FWD_WIDTH(FWD_WIDTH),
        .MEM_DEPTH(64),
        .INIT_SORT(1)
    ) dut (
        .clk(clk),
        .rst(rst),
        .out_if_pc(out_if_pc),
        .out_if_instruction(out_if_instruction),
        .out_id_instruction(out_id_instruction),
        .out_ex_alu_result(out_ex_alu_result),
        .out_mem_alu_result(out_mem_alu_result),
        .out_wb_write_data(out_wb_write_data),
        .out_wb_write_reg(out_wb_write_reg),
        .out_wb_reg_write(out_wb_reg_write),
        .out_stall(out_stall),
        .out_flush(out_flush),
        .out_forward_a(out_forward_a),
        .out_forward_b(out_forward_b),
        .dbg_reg_addr(dbg_reg_addr),
        .dbg_reg_data(dbg_reg_data),
        .dbg_mem_addr(dbg_mem_addr),
        .dbg_mem_data(dbg_mem_data),
        .dbg_v0(v0), .dbg_v1(v1), .dbg_v2(v2), .dbg_v3(v3), .dbg_v4(v4)
    );

    always #5 clk = ~clk;

    // Monitoramento ciclo-a-ciclo dos mecanismos de hazard e do fluxo de controle
    always @(posedge clk) begin
        if (!rst) begin
            cycles = cycles + 1;
            if (out_forward_a == 2'b10 || out_forward_b == 2'b10) ex_mem_fwd_cnt = ex_mem_fwd_cnt + 1;
            if (out_forward_a == 2'b01 || out_forward_b == 2'b01) mem_wb_fwd_cnt = mem_wb_fwd_cnt + 1;
            if (out_stall)                                        stall_cnt      = stall_cnt + 1;
            if (out_flush)                                        flush_cnt      = flush_cnt + 1;
            if (dut.ex_jal)                                       jal_cnt        = jal_cnt + 1;
            if (dut.ex_is_jr)                                     jr_cnt         = jr_cnt + 1;
            if (dut.mem_pc_src_branch &&  dut.mem_branch_ne)      bne_taken_cnt  = bne_taken_cnt + 1;
            if (dut.mem_pc_src_branch && !dut.mem_branch_ne)      beq_taken_cnt  = beq_taken_cnt + 1;
            if (dut.ex_is_jr === 1'b0 && dut.ex_jal && dut.ex_exec_result != 32'h0000_0010)
                swap_calls = swap_calls + 1;                      // jal swap (ret != 0x10)
        end
    end

    task reset_counters;
        begin
            cycles = 0; ex_mem_fwd_cnt = 0; mem_wb_fwd_cnt = 0; stall_cnt = 0; flush_cnt = 0;
            jal_cnt = 0; jr_cnt = 0; bne_taken_cnt = 0; beq_taken_cnt = 0; swap_calls = 0;
        end
    endtask

    task run_until_halt;
        begin
            halted = 1'b0;
            drain  = 0;
            while (!halted && cycles < MAX_CYCLES) begin
                @(negedge clk);
                if (out_id_instruction == HALT_INSTR)
                    drain = drain + 1;
                if (drain >= 6)               // halt em loop: deixa drenar ate WB
                    halted = 1'b1;
            end
        end
    endtask

    initial begin
        $dumpfile("sim_tb_mips_pipeline_sort.vcd");
        $dumpvars(0, tb_mips_pipeline_sort);

        $display("=== INICIANDO TESTBENCH DA 4a ENTREGA: SORT/SWAP NO MIPS PIPELINE ===");
        clk = 0; rst = 1; dbg_reg_addr = 5'd0; dbg_mem_addr = 32'h0000_0014;
        reset_counters;

        #12;
        // 1. Estado inicial da memoria de dados
        if (v0 == 5 && v1 == 4 && v2 == 3 && v3 == 2 && v4 == 1 && dbg_mem_data == 5)
            $display("[PASS] Estado inicial: v = [%0d %0d %0d %0d %0d], n = %0d", v0, v1, v2, v3, v4, dbg_mem_data);
        else
            $display("[FAIL] Estado inicial: v = [%0d %0d %0d %0d %0d], n = %0d", v0, v1, v2, v3, v4, dbg_mem_data);

        @(negedge clk);
        rst = 0;
        run_until_halt;

        // 2. Termino sem timeout
        if (halted)
            $display("[PASS] Programa concluido e estacionado no halt (PC=0x%h) em %0d ciclos.", out_if_pc, cycles);
        else
            $display("[FAIL] Timeout de %0d ciclos: PC=0x%h", MAX_CYCLES, out_if_pc);

        // 3. Vetor ordenado
        ordered_ok = (v0 == 1 && v1 == 2 && v2 == 3 && v3 == 4 && v4 == 5);
        if (ordered_ok)
            $display("[PASS] Ordenacao: [5 4 3 2 1] -> [%0d %0d %0d %0d %0d]", v0, v1, v2, v3, v4);
        else
            $display("[FAIL] Ordenacao: obtido [%0d %0d %0d %0d %0d]", v0, v1, v2, v3, v4);

        // 4. Registradores de argumento e convencao de chamada
        if (dut.rf.registers[4] == 32'd0 && dut.rf.registers[5] == 32'd5)
            $display("[PASS] Argumentos: $a0 (v) = 0x%h, $a1 (n) = %0d", dut.rf.registers[4], dut.rf.registers[5]);
        else
            $display("[FAIL] Argumentos: $a0 = 0x%h, $a1 = %0d", dut.rf.registers[4], dut.rf.registers[5]);

        if (dut.rf.registers[29] == 32'h0000_0100 && dut.rf.registers[31] == 32'h0000_0010)
            $display("[PASS] Pilha e retorno: $sp = 0x%h (restaurado), $ra = 0x%h", dut.rf.registers[29], dut.rf.registers[31]);
        else
            $display("[FAIL] Pilha e retorno: $sp = 0x%h, $ra = 0x%h", dut.rf.registers[29], dut.rf.registers[31]);

        if (dut.rf.registers[16] == 0 && dut.rf.registers[17] == 0 &&
            dut.rf.registers[18] == 0 && dut.rf.registers[19] == 0)
            $display("[PASS] Callee-saved: $s0 (i), $s1 (j), $s2, $s3 restaurados a partir da pilha.");
        else
            $display("[FAIL] Callee-saved: $s0=%0d $s1=%0d $s2=%0d $s3=%0d", dut.rf.registers[16],
                     dut.rf.registers[17], dut.rf.registers[18], dut.rf.registers[19]);

        // Quadro de pilha salvo: $ra em 0xFC (word 63) e i/j finais em 0xEC/0xF0
        if (dut.dmem.mem[63] == 32'h0000_0010)
            $display("[PASS] Quadro de pilha: Mem[$sp+16] = $ra salvo = 0x%h", dut.dmem.mem[63]);
        else
            $display("[FAIL] Quadro de pilha: Mem[0xFC] = 0x%h", dut.dmem.mem[63]);

        // 5. Instrucoes novas exercitadas (jal / jr / bne) e numero de swaps
        if (swap_calls == 10 && jal_cnt == 11 && jr_cnt == 11)
            $display("[PASS] jal/jr: %0d chamadas a swap + 1 a sort (jal=%0d, jr=%0d).", swap_calls, jal_cnt, jr_cnt);
        else
            $display("[FAIL] jal/jr: swaps=%0d jal=%0d jr=%0d (esperado 10/11/11)", swap_calls, jal_cnt, jr_cnt);

        if (bne_taken_cnt == 5 && beq_taken_cnt > 0)
            $display("[PASS] Desvios: bne tomados = %0d (saida do laco j<0), beq tomados = %0d.", bne_taken_cnt, beq_taken_cnt);
        else
            $display("[FAIL] Desvios: bne=%0d beq=%0d", bne_taken_cnt, beq_taken_cnt);

        // 6. Mitigacao de hazards ativa durante o sort
        if (ex_mem_fwd_cnt > 0 && mem_wb_fwd_cnt > 0 && stall_cnt > 0 && flush_cnt > 0)
            $display("[PASS] Hazards: Fwd EX/MEM=%0d, Fwd MEM/WB=%0d, Load-Use Stalls=%0d, Flushes=%0d",
                     ex_mem_fwd_cnt, mem_wb_fwd_cnt, stall_cnt, flush_cnt);
        else
            $display("[FAIL] Hazards: Fwd EX/MEM=%0d, Fwd MEM/WB=%0d, Stalls=%0d, Flushes=%0d",
                     ex_mem_fwd_cnt, mem_wb_fwd_cnt, stall_cnt, flush_cnt);

        // 7. Porta de depuracao do banco de registradores
        dbg_reg_addr = 5'd29;
        #1;
        if (dbg_reg_data == 32'h0000_0100)
            $display("[PASS] Porta dbg_reg: rf[$sp] = 0x%h", dbg_reg_data);
        else
            $display("[FAIL] Porta dbg_reg: rf[$sp] = 0x%h", dbg_reg_data);

        // 8. Reset restaura o vetor e permite reexecucao deterministica
        @(negedge clk); rst = 1;
        @(negedge clk);
        if (v0 == 5 && v1 == 4 && v2 == 3 && v3 == 2 && v4 == 1 && out_if_pc == 0 && dut.rf.registers[29] == 0)
            $display("[PASS] Reset: vetor restaurado [%0d %0d %0d %0d %0d], PC=0, registradores zerados.", v0, v1, v2, v3, v4);
        else
            $display("[FAIL] Reset: v = [%0d %0d %0d %0d %0d], PC=0x%h", v0, v1, v2, v3, v4, out_if_pc);

        reset_counters;
        rst = 0;
        run_until_halt;
        if (halted && v0 == 1 && v1 == 2 && v2 == 3 && v3 == 4 && v4 == 5)
            $display("[PASS] Reexecucao apos reset: vetor novamente ordenado em %0d ciclos.", cycles);
        else
            $display("[FAIL] Reexecucao apos reset: v = [%0d %0d %0d %0d %0d]", v0, v1, v2, v3, v4);

        $display("=== FIM DO TESTBENCH DA 4a ENTREGA ===");
        $finish;
    end

endmodule
