`timescale 1ns / 1ps

module tb_alu_control_unit;

    parameter ALU_OP_WIDTH   = 2;
    parameter FUNCT_WIDTH    = 6;
    parameter ALU_CTRL_WIDTH = 4;

    reg  [ALU_OP_WIDTH-1:0]   alu_op;
    reg  [FUNCT_WIDTH-1:0]    funct;
    wire [ALU_CTRL_WIDTH-1:0] alu_control;

    alu_control_unit #(
        .ALU_OP_WIDTH(ALU_OP_WIDTH),
        .FUNCT_WIDTH(FUNCT_WIDTH),
        .ALU_CTRL_WIDTH(ALU_CTRL_WIDTH)
    ) dut (
        .alu_op(alu_op),
        .funct(funct),
        .alu_control(alu_control)
    );

    initial begin
        $dumpfile("sim_tb_alu_control_unit.vcd");
        $dumpvars(0, tb_alu_control_unit);

        $display("=== INICIANDO TESTBENCH DA ALU CONTROL UNIT ===");

        // 1. lw / sw (ALUOp = 00 -> ADD 0010)
        alu_op = 2'b00; funct = 6'bxxxxxx;
        #10;
        if (alu_control == 4'b0010)
            $display("[PASS] lw/sw (ALUOp=00): alu_control = %b (ADD)", alu_control);
        else
            $display("[FAIL] lw/sw (ALUOp=00): obtido %b", alu_control);

        // 2. beq (ALUOp = 01 -> SUB 0110)
        alu_op = 2'b01; funct = 6'bxxxxxx;
        #10;
        if (alu_control == 4'b0110)
            $display("[PASS] beq (ALUOp=01): alu_control = %b (SUB)", alu_control);
        else
            $display("[FAIL] beq (ALUOp=01): obtido %b", alu_control);

        // 3. Tipo-R: add (funct = 100000 -> 0010)
        alu_op = 2'b10; funct = 6'b100000;
        #10;
        if (alu_control == 4'b0010)
            $display("[PASS] Tipo-R add (100000): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R add: obtido %b", alu_control);

        // 4. Tipo-R: sub (funct = 100010 -> 0110)
        alu_op = 2'b10; funct = 6'b100010;
        #10;
        if (alu_control == 4'b0110)
            $display("[PASS] Tipo-R sub (100010): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R sub: obtido %b", alu_control);

        // 5. Tipo-R: and (funct = 100100 -> 0000)
        alu_op = 2'b10; funct = 6'b100100;
        #10;
        if (alu_control == 4'b0000)
            $display("[PASS] Tipo-R and (100100): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R and: obtido %b", alu_control);

        // 6. Tipo-R: or (funct = 100101 -> 0001)
        alu_op = 2'b10; funct = 6'b100101;
        #10;
        if (alu_control == 4'b0001)
            $display("[PASS] Tipo-R or (100101): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R or: obtido %b", alu_control);

        // 7. Tipo-R: slt (funct = 101010 -> 0111)
        alu_op = 2'b10; funct = 6'b101010;
        #10;
        if (alu_control == 4'b0111)
            $display("[PASS] Tipo-R slt (101010): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R slt: obtido %b", alu_control);

        // 8. Tipo-R: sll (funct = 000000 -> 1000)
        alu_op = 2'b10; funct = 6'b000000;
        #10;
        if (alu_control == 4'b1000)
            $display("[PASS] Tipo-R sll (000000): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R sll: obtido %b", alu_control);

        // 9. Tipo-R: jr (funct = 001000 -> 1001)
        alu_op = 2'b10; funct = 6'b001000;
        #10;
        if (alu_control == 4'b1001)
            $display("[PASS] Tipo-R jr (001000): alu_control = %b", alu_control);
        else
            $display("[FAIL] Tipo-R jr: obtido %b", alu_control);

        $display("=== FIM DO TESTBENCH DA ALU CONTROL UNIT ===");
        $finish;
    end

endmodule
