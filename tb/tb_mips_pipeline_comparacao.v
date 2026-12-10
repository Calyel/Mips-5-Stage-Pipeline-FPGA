`timescale 1ns / 1ps

// =============================================================================
// Testbench Comparativo: 3a Entrega (Sem Tratamento de Hazards) vs 4a Entrega
// Executa lado a lado:
//   1) Programa de hazards da 3a Entrega (ENABLE_HAZARD_CTRL = 0 vs 1)
//   2) Programa Bubble Sort (sort/swap) da 4a Entrega (ENABLE_HAZARD_CTRL = 0 vs 1)
// Gera metricas exatas de Ciclos, IC (Instrucoes Executadas), CPI e falhas
// decorrentes da ausencia de Forwarding, Load-Use Stall e Control Flush.
// =============================================================================
module tb_mips_pipeline_comparacao;

    parameter DATA_WIDTH     = 32;
    parameter ADDR_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;
    parameter FWD_WIDTH      = 2;
    parameter MAX_CYCLES     = 600;
    parameter [DATA_WIDTH-1:0] HALT_INSTR = 32'h0800_0006;

    reg clk;
    reg rst;

    // Instancia A: Programa de hazards da 3a Entrega SEM tratamento (ENABLE_HAZARD_CTRL = 0)
    wire [ADDR_WIDTH-1:0] p3_no_pc;
    wire                  p3_no_stall, p3_no_flush;
    wire [FWD_WIDTH-1:0]  p3_no_fa, p3_no_fb;

    mips_pipeline #(
        .INIT_SORT(0),
        .ENABLE_HAZARD_CTRL(0)
    ) dut_p3_no_ctrl (
        .clk(clk), .rst(rst),
        .out_if_pc(p3_no_pc),
        .out_if_instruction(), .out_id_instruction(),
        .out_ex_alu_result(), .out_mem_alu_result(),
        .out_wb_write_data(), .out_wb_write_reg(), .out_wb_reg_write(),
        .out_stall(p3_no_stall), .out_flush(p3_no_flush),
        .out_forward_a(p3_no_fa), .out_forward_b(p3_no_fb),
        .dbg_reg_addr(5'd0), .dbg_reg_data(),
        .dbg_mem_addr(32'd0), .dbg_mem_data(),
        .dbg_v0(), .dbg_v1(), .dbg_v2(), .dbg_v3(), .dbg_v4()
    );

    // Instancia B: Programa sort/swap SEM tratamento (ENABLE_HAZARD_CTRL = 0)
    wire [ADDR_WIDTH-1:0] sort_no_pc;
    wire [DATA_WIDTH-1:0] sort_no_v0, sort_no_v1, sort_no_v2, sort_no_v3, sort_no_v4;

    mips_pipeline #(
        .MEM_DEPTH(64),
        .INIT_SORT(1),
        .ENABLE_HAZARD_CTRL(0)
    ) dut_sort_no_ctrl (
        .clk(clk), .rst(rst),
        .out_if_pc(sort_no_pc),
        .out_if_instruction(), .out_id_instruction(),
        .out_ex_alu_result(), .out_mem_alu_result(),
        .out_wb_write_data(), .out_wb_write_reg(), .out_wb_reg_write(),
        .out_stall(), .out_flush(), .out_forward_a(), .out_forward_b(),
        .dbg_reg_addr(5'd0), .dbg_reg_data(),
        .dbg_mem_addr(32'd0), .dbg_mem_data(),
        .dbg_v0(sort_no_v0), .dbg_v1(sort_no_v1), .dbg_v2(sort_no_v2),
        .dbg_v3(sort_no_v3), .dbg_v4(sort_no_v4)
    );

    // Instancia C: Programa sort/swap COM tratamento (4a Entrega: ENABLE_HAZARD_CTRL = 1)
    wire [ADDR_WIDTH-1:0] sort_ok_pc;
    wire [DATA_WIDTH-1:0] sort_ok_id_instr;
    wire                  sort_ok_stall, sort_ok_flush;
    wire [FWD_WIDTH-1:0]  sort_ok_fa, sort_ok_fb;
    wire [DATA_WIDTH-1:0] sort_ok_v0, sort_ok_v1, sort_ok_v2, sort_ok_v3, sort_ok_v4;

    mips_pipeline #(
        .MEM_DEPTH(64),
        .INIT_SORT(1),
        .ENABLE_HAZARD_CTRL(1)
    ) dut_sort_ctrl (
        .clk(clk), .rst(rst),
        .out_if_pc(sort_ok_pc),
        .out_if_instruction(), .out_id_instruction(sort_ok_id_instr),
        .out_ex_alu_result(), .out_mem_alu_result(),
        .out_wb_write_data(), .out_wb_write_reg(), .out_wb_reg_write(),
        .out_stall(sort_ok_stall), .out_flush(sort_ok_flush),
        .out_forward_a(sort_ok_fa), .out_forward_b(sort_ok_fb),
        .dbg_reg_addr(5'd0), .dbg_reg_data(),
        .dbg_mem_addr(32'd0), .dbg_mem_data(),
        .dbg_v0(sort_ok_v0), .dbg_v1(sort_ok_v1), .dbg_v2(sort_ok_v2),
        .dbg_v3(sort_ok_v3), .dbg_v4(sort_ok_v4)
    );

    always #5 clk = ~clk;

    integer k;
    integer cycles_ok;
    integer valid_ic_ok;
    integer stall_cycles_ok;
    integer flush_cycles_ok;
    integer drain_ok;
    reg     halted_ok;

    // Rastreia instrucoes validas que efetivamente entram em EX/MEM (excluindo bolhas NOP = 0)
    // e que nao sao descartadas por branch_taken em EX/MEM
    reg [DATA_WIDTH-1:0] ex_instr_track;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ex_instr_track  <= 32'd0;
            cycles_ok       <= 0;
            valid_ic_ok     <= 0;
            stall_cycles_ok <= 0;
            flush_cycles_ok <= 0;
        end else if (!halted_ok) begin
            cycles_ok <= cycles_ok + 1;
            if (sort_ok_stall) stall_cycles_ok <= stall_cycles_ok + 1;
            if (sort_ok_flush) flush_cycles_ok <= flush_cycles_ok + 1;

            if (dut_sort_ctrl.id_ex_flush)
                ex_instr_track <= 32'd0;
            else
                ex_instr_track <= sort_ok_id_instr;

            // Conta instrucao comprometida ao passar de EX para MEM (se nao sofreu flush e nao e o loop extra de halt)
            if ((ex_instr_track != 32'd0) && !dut_sort_ctrl.ex_mem_flush &&
                !((ex_instr_track == HALT_INSTR) && (drain_ok > 0)))
                valid_ic_ok <= valid_ic_ok + 1;
        end
    end

    initial begin
        $dumpfile("sim_tb_mips_pipeline_comparacao.vcd");
        $dumpvars(0, tb_mips_pipeline_comparacao);

        $display("=========================================================================");
        $display(" COMPARATIVO: PIPELINE SEM TRATAMENTO (3a) vs COM TRATAMENTO (4a)");
        $display("=========================================================================");

        clk       = 0;
        rst       = 1;
        halted_ok = 0;
        drain_ok  = 0;

        // Carrega programa da 3a entrega na instancia A (sem tratamento)
        #1;
        for (k = 0; k < 256; k = k + 1)
            dut_p3_no_ctrl.imem.mem[k] = 32'h0000_0000;

        dut_p3_no_ctrl.imem.mem[0]  = 32'h2008000A; // addi $t0, $zero, 10
        dut_p3_no_ctrl.imem.mem[1]  = 32'h20090014; // addi $t1, $zero, 20
        dut_p3_no_ctrl.imem.mem[2]  = 32'h01095020; // add  $t2, $t0, $t1   (RAW sem fwd!)
        dut_p3_no_ctrl.imem.mem[3]  = 32'h01485822; // sub  $t3, $t2, $t0   (RAW sem fwd!)
        dut_p3_no_ctrl.imem.mem[4]  = 32'hAC0A0000; // sw   $t2, 0($zero)
        dut_p3_no_ctrl.imem.mem[5]  = 32'h8C0C0000; // lw   $t4, 0($zero)
        dut_p3_no_ctrl.imem.mem[6]  = 32'h01886820; // add  $t5, $t4, $t0   (Load-Use sem stall!)
        dut_p3_no_ctrl.imem.mem[7]  = 32'h112B0002; // beq  $t1, $t3, +2
        dut_p3_no_ctrl.imem.mem[8]  = 32'h200E0063; // addi $t6, $zero, 99  (nao descartada!)
        dut_p3_no_ctrl.imem.mem[9]  = 32'h200E0063; // addi $t6, $zero, 99  (nao descartada!)
        dut_p3_no_ctrl.imem.mem[10] = 32'h0800000C; // j    0x30
        dut_p3_no_ctrl.imem.mem[11] = 32'h200E0058; // addi $t6, $zero, 88  (nao descartada!)
        dut_p3_no_ctrl.imem.mem[12] = 32'h21AF0005; // addi $t7, $t5, 5

        #14;
        rst = 0;

        // Aguarda conclusao do sort na instancia com controle (dut_sort_ctrl)
        while (!halted_ok && cycles_ok < MAX_CYCLES) begin
            @(negedge clk);
            if (sort_ok_id_instr == HALT_INSTR)
                drain_ok = drain_ok + 1;
            if (drain_ok >= 6)
                halted_ok = 1'b1;
        end
        #20;

        // 1. Verifica que sem tratamento (3a entrega conceitual), o programa de hazards sofre corrupcao esperada
        if (p3_no_stall == 0 && p3_no_flush == 0 && p3_no_fa == 2'b00 && p3_no_fb == 2'b00 &&
            (dut_p3_no_ctrl.rf.registers[10] != 32'd30 ||
             dut_p3_no_ctrl.rf.registers[14] != 32'd0)) begin
            $display("[PASS] 3a Entrega (Sem Tratamento - Programa Hazards):");
            $display("       Stall=0, Flush=0, Fwd=00 -> $t2=%0d (esp.30), $t3=%0d (esp.20), $t5=%0d (esp.40), $t6=%0d (esp.0, corrompido!)",
                     dut_p3_no_ctrl.rf.registers[10], dut_p3_no_ctrl.rf.registers[11],
                     dut_p3_no_ctrl.rf.registers[13], dut_p3_no_ctrl.rf.registers[14]);
        end else begin
            $display("[FAIL] 3a Entrega Sem Tratamento nao exibiu o efeito esperado.");
        end

        // 2. Verifica que o sort SEM tratamento falha em ordenar o vetor
        if (!(sort_no_v0 == 1 && sort_no_v1 == 2 && sort_no_v2 == 3 && sort_no_v3 == 4 && sort_no_v4 == 5)) begin
            $display("[PASS] 3a Entrega (Sem Tratamento - Bubble Sort): vetor NAO ordenou = [%0d %0d %0d %0d %0d], $sp=0x%h",
                     sort_no_v0, sort_no_v1, sort_no_v2, sort_no_v3, sort_no_v4,
                     dut_sort_no_ctrl.rf.registers[29]);
        end else begin
            $display("[FAIL] Sort sem tratamento ordenou inesperadamente!");
        end

        // 3. Verifica que o sort COM tratamento ordena corretamente e exibe metricas completas
        if (halted_ok && sort_ok_v0 == 1 && sort_ok_v1 == 2 && sort_ok_v2 == 3 && sort_ok_v3 == 4 && sort_ok_v4 == 5) begin
            $display("[PASS] 4a Entrega (Com Tratamento - Bubble Sort): vetor = [%0d %0d %0d %0d %0d]",
                     sort_ok_v0, sort_ok_v1, sort_ok_v2, sort_ok_v3, sort_ok_v4);
            $display("       Metricas (Aula 02 / Unid. 4): Ciclos = %0d | IC (Validas) = %0d | Stalls = %0d | Flushes = %0d",
                     cycles_ok, valid_ic_ok, stall_cycles_ok, flush_cycles_ok);
        end else begin
            $display("[FAIL] 4a Entrega Com Tratamento falhou.");
        end

        $display("=========================================================================");
        $finish;
    end

endmodule
