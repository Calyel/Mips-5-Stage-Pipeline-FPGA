`timescale 1ns / 1ps

module tb_control_unit;

    parameter OPCODE_WIDTH = 6;
    parameter ALU_OP_WIDTH = 2;

    reg  [OPCODE_WIDTH-1:0] opcode;
    wire                    reg_dst;
    wire                    branch;
    wire                    mem_read;
    wire                    mem_to_reg;
    wire [ALU_OP_WIDTH-1:0] alu_op;
    wire                    mem_write;
    wire                    alu_src;
    wire                    reg_write;
    wire                    jump;
    wire                    branch_ne;
    wire                    jal;

    control_unit #(
        .OPCODE_WIDTH(OPCODE_WIDTH),
        .ALU_OP_WIDTH(ALU_OP_WIDTH)
    ) dut (
        .opcode(opcode),
        .reg_dst(reg_dst),
        .branch(branch),
        .mem_read(mem_read),
        .mem_to_reg(mem_to_reg),
        .alu_op(alu_op),
        .mem_write(mem_write),
        .alu_src(alu_src),
        .reg_write(reg_write),
        .jump(jump),
        .branch_ne(branch_ne),
        .jal(jal)
    );

    initial begin
        $dumpfile("sim_tb_control_unit.vcd");
        $dumpvars(0, tb_control_unit);

        $display("=== INICIANDO TESTBENCH DA UNIDADE DE CONTROLE ===");

        // 1. Tipo-R (opcode = 000000)
        opcode = 6'b000000;
        #10;
        if (reg_dst == 1 && alu_src == 0 && mem_to_reg == 0 && reg_write == 1 &&
            mem_read == 0 && mem_write == 0 && branch == 0 && jump == 0 && alu_op == 2'b10)
            $display("[PASS] Tipo-R (000000): RegDst=%b, RegWrite=%b, ALUOp=%b", reg_dst, reg_write, alu_op);
        else
            $display("[FAIL] Tipo-R (000000): Sinais incorretos!");

        // 2. lw (opcode = 100011)
        opcode = 6'b100011;
        #10;
        if (reg_dst == 0 && alu_src == 1 && mem_to_reg == 1 && reg_write == 1 &&
            mem_read == 1 && mem_write == 0 && branch == 0 && jump == 0 && alu_op == 2'b00)
            $display("[PASS] lw (100011): ALUSrc=%b, MemtoReg=%b, RegWrite=%b, MemRead=%b, ALUOp=%b",
                     alu_src, mem_to_reg, reg_write, mem_read, alu_op);
        else
            $display("[FAIL] lw (100011): Sinais incorretos!");

        // 3. sw (opcode = 101011)
        opcode = 6'b101011;
        #10;
        if (alu_src == 1 && reg_write == 0 && mem_read == 0 &&
            mem_write == 1 && branch == 0 && jump == 0 && alu_op == 2'b00)
            $display("[PASS] sw (101011): ALUSrc=%b, MemWrite=%b, RegWrite=%b, ALUOp=%b",
                     alu_src, mem_write, reg_write, alu_op);
        else
            $display("[FAIL] sw (101011): Sinais incorretos!");

        // 4. beq (opcode = 000100)
        opcode = 6'b000100;
        #10;
        if (alu_src == 0 && reg_write == 0 && mem_read == 0 &&
            mem_write == 0 && branch == 1 && jump == 0 && alu_op == 2'b01)
            $display("[PASS] beq (000100): Branch=%b, ALUOp=%b, RegWrite=%b",
                     branch, alu_op, reg_write);
        else
            $display("[FAIL] beq (000100): Sinais incorretos!");

        // 5. j (opcode = 000010)
        opcode = 6'b000010;
        #10;
        if (jump == 1 && reg_write == 0 && mem_read == 0 && mem_write == 0 && branch == 0)
            $display("[PASS] j (000010): Jump=%b, RegWrite=%b, MemWrite=%b",
                     jump, reg_write, mem_write);
        else
            $display("[FAIL] j (000010): Sinais incorretos!");

        // 6. addi (opcode = 001000)
        opcode = 6'b001000;
        #10;
        if (reg_dst == 0 && alu_src == 1 && mem_to_reg == 0 && reg_write == 1 && alu_op == 2'b00)
            $display("[PASS] addi (001000): ALUSrc=%b, RegWrite=%b, ALUOp=%b",
                     alu_src, reg_write, alu_op);
        else
            $display("[FAIL] addi (001000): Sinais incorretos!");

        // 7. bne (opcode = 000101)
        opcode = 6'b000101;
        #10;
        if (branch == 1 && branch_ne == 1 && reg_write == 0 && mem_write == 0 && jump == 0 && alu_op == 2'b01)
            $display("[PASS] bne (000101): Branch=%b, BranchNE=%b, ALUOp=%b", branch, branch_ne, alu_op);
        else
            $display("[FAIL] bne (000101): Sinais incorretos!");

        // 8. addiu (opcode = 001001)
        opcode = 6'b001001;
        #10;
        if (reg_dst == 0 && alu_src == 1 && reg_write == 1 && mem_write == 0 && branch == 0 && alu_op == 2'b00)
            $display("[PASS] addiu (001001): ALUSrc=%b, RegWrite=%b, ALUOp=%b", alu_src, reg_write, alu_op);
        else
            $display("[FAIL] addiu (001001): Sinais incorretos!");

        // 9. jal (opcode = 000011)
        opcode = 6'b000011;
        #10;
        if (jump == 1 && jal == 1 && reg_write == 1 && mem_write == 0 && branch == 0)
            $display("[PASS] jal (000011): Jump=%b, JAL=%b, RegWrite=%b ($ra <- PC+4)", jump, jal, reg_write);
        else
            $display("[FAIL] jal (000011): Sinais incorretos!");

        // 10. Opcode inválido/desconhecido (111111) -> estado seguro (NOP)
        opcode = 6'b111111;
        #10;
        if (reg_write == 0 && mem_write == 0 && branch == 0 && jump == 0)
            $display("[PASS] Default/NOP (111111): Todos os sinais de escrita/desvio desativados.");
        else
            $display("[FAIL] Default/NOP (111111): Sinais incorretos!");

        $display("=== FIM DO TESTBENCH DA UNIDADE DE CONTROLE ===");
        $finish;
    end

endmodule
