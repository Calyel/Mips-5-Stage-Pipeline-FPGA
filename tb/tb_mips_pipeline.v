`timescale 1ns / 1ps

module tb_mips_pipeline;

    parameter DATA_WIDTH     = 32;
    parameter ADDR_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;
    parameter FWD_WIDTH      = 2;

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

    integer k;
    reg saw_ex_mem_fwd;
    reg saw_mem_wb_fwd;
    reg saw_load_use_stall;
    reg saw_control_flush;

    mips_pipeline #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .FWD_WIDTH(FWD_WIDTH),
        .INIT_SORT(0)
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
        .dbg_reg_addr(5'd0),
        .dbg_reg_data(),
        .dbg_mem_addr(32'd0),
        .dbg_mem_data(),
        .dbg_v0(), .dbg_v1(), .dbg_v2(), .dbg_v3(), .dbg_v4()
    );

    // Clock de 10 ns (100 MHz)
    always #5 clk = ~clk;

    // Monitoramento contínuo de eventos de Forwarding, Stall e Flush
    always @(posedge clk) begin
        if (!rst) begin
            if (out_forward_a == 2'b10 || out_forward_b == 2'b10)
                saw_ex_mem_fwd <= 1'b1;
            if (out_forward_a == 2'b01 || out_forward_b == 2'b01)
                saw_mem_wb_fwd <= 1'b1;
            if (out_stall)
                saw_load_use_stall <= 1'b1;
            if (out_flush)
                saw_control_flush <= 1'b1;
        end
    end

    initial begin
        $dumpfile("sim_tb_mips_pipeline.vcd");
        $dumpvars(0, tb_mips_pipeline);

        $display("=== INICIANDO TESTBENCH INTEGRADO DO MIPS PIPELINE DE 5 ESTAGIOS ===");
        clk = 0;
        rst = 1;
        saw_ex_mem_fwd     = 0;
        saw_mem_wb_fwd     = 0;
        saw_load_use_stall = 0;
        saw_control_flush  = 0;

        // Carrega programa de validação completa de Pipeline na Memória de Instruções:
        // Testa: 1) Forwarding EX/MEM e MEM/WB; 2) Bypass WB->ID; 3) Load-Use Stall; 4) Branch Taken Flush; 5) Jump Flush
        #1;
        for (k = 0; k < 256; k = k + 1)
            dut.imem.mem[k] = 32'h0000_0000;

        // Fase 1: Inicialização e Hazards de Dados (Forwarding EX/MEM e MEM/WB)
        dut.imem.mem[0]  = 32'h2008000A; // PC=0x00: addi $t0($8),  $zero, 10   -> $t0 = 10
        dut.imem.mem[1]  = 32'h20090014; // PC=0x04: addi $t1($9),  $zero, 20   -> $t1 = 20
        dut.imem.mem[2]  = 32'h01095020; // PC=0x08: add  $t2($10), $t0, $t1    -> $t2 = 30 (Fwd MEM/WB p/ $t0 e EX/MEM p/ $t1)
        dut.imem.mem[3]  = 32'h01485822; // PC=0x0C: sub  $t3($11), $t2, $t0    -> $t3 = 20 (Fwd EX/MEM p/ $t2 e Bypass WB->ID p/ $t0)

        // Fase 2: Memória (sw/lw) e Conflito Load-Use (Stall de 1 ciclo + Forwarding MEM/WB)
        dut.imem.mem[4]  = 32'hAC0A0000; // PC=0x10: sw   $t2($10), 0($zero)    -> Mem[0] = 30
        dut.imem.mem[5]  = 32'h8C0C0000; // PC=0x14: lw   $t4($12), 0($zero)    -> $t4 = 30
        dut.imem.mem[6]  = 32'h01886820; // PC=0x18: add  $t5($13), $t4, $t0    -> $t5 = 40 (Load-Use Stall em $t4 + Fwd MEM/WB!)

        // Fase 3: Hazards de Controle (beq tomado com Flush + j com Flush)
        dut.imem.mem[7]  = 32'h112B0002; // PC=0x1C: beq  $t1($9), $t3($11), +2 -> 20 == 20 (Tomado! Salta para PC=0x28 = mem[10])
        dut.imem.mem[8]  = 32'h200E0063; // PC=0x20: addi $t6($14), $zero, 99   -> (Deve sofrer FLUSH pelo beq!)
        dut.imem.mem[9]  = 32'h200E0063; // PC=0x24: addi $t6($14), $zero, 99   -> (Deve sofrer FLUSH pelo beq!)
        dut.imem.mem[10] = 32'h0800000C; // PC=0x28: j    0x00000030 (mem[12])  -> Salto incondicional para PC=0x30
        dut.imem.mem[11] = 32'h200E0058; // PC=0x2C: addi $t6($14), $zero, 88   -> (Deve sofrer FLUSH pelo jump!)
        dut.imem.mem[12] = 32'h21AF0005; // PC=0x30: addi $t7($15), $t5($13), 5 -> $t7 = 40 + 5 = 45

        #14;
        rst = 0;

        // Aguarda 22 ciclos de clock (220 ns) para conclusão de todos os estágios até WB
        #220;

        // 1. Verificação de Forwarding EX/MEM e MEM/WB
        if (saw_ex_mem_fwd && saw_mem_wb_fwd &&
            dut.rf.registers[8] == 32'd10 &&
            dut.rf.registers[9] == 32'd20 &&
            dut.rf.registers[10] == 32'd30 &&
            dut.rf.registers[11] == 32'd20)
            $display("[PASS] Forwarding EX/MEM e MEM/WB: $t0=%0d, $t1=%0d, $t2=%0d, $t3=%0d",
                     dut.rf.registers[8], dut.rf.registers[9], dut.rf.registers[10], dut.rf.registers[11]);
        else
            $display("[FAIL] Forwarding EX/MEM e MEM/WB: $t0=%0d, $t1=%0d, $t2=%0d, $t3=%0d",
                     dut.rf.registers[8], dut.rf.registers[9], dut.rf.registers[10], dut.rf.registers[11]);

        // 2. Verificação de Acesso à Memória e Resolução de Load-Use Hazard (Stall + Forwarding)
        if (saw_load_use_stall &&
            dut.dmem.mem[0] == 32'd30 &&
            dut.rf.registers[12] == 32'd30 &&
            dut.rf.registers[13] == 32'd40)
            $display("[PASS] Load-Use Stall e Memoria: Mem[0]=%0d, $t4(lw)=%0d, $t5(add pos-lw)=%0d",
                     dut.dmem.mem[0], dut.rf.registers[12], dut.rf.registers[13]);
        else
            $display("[FAIL] Load-Use Stall: stall=%b, Mem[0]=%0d, $t4=%0d, $t5=%0d",
                     saw_load_use_stall, dut.dmem.mem[0], dut.rf.registers[12], dut.rf.registers[13]);

        // 3. Verificação de Hazards de Controle (Flush de instruções descartadas em beq e j)
        if (saw_control_flush &&
            dut.rf.registers[14] == 32'd0 &&
            dut.rf.registers[15] == 32'd45)
            $display("[PASS] Control Hazards (beq e j com Flush): $t6(descartado)=%0d, $t7(alvo final)=%0d",
                     dut.rf.registers[14], dut.rf.registers[15]);
        else
            $display("[FAIL] Control Hazards: flush=%b, $t6=%0d (esperado 0), $t7=%0d (esperado 45)",
                     saw_control_flush, dut.rf.registers[14], dut.rf.registers[15]);

        $display("=== FIM DO TESTBENCH INTEGRADO DO MIPS PIPELINE ===");
        $finish;
    end

endmodule
