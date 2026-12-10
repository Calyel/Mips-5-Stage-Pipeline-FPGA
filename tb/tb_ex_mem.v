`timescale 1ns / 1ps

module tb_ex_mem;

    parameter DATA_WIDTH     = 32;
    parameter ADDR_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;

    reg                       clk, rst, flush;
    reg                       ex_reg_write, ex_mem_to_reg, ex_branch, ex_mem_read, ex_mem_write, ex_alu_zero, ex_branch_ne;
    reg  [ADDR_WIDTH-1:0]     ex_pc_branch;
    reg  [DATA_WIDTH-1:0]     ex_alu_result, ex_write_data;
    reg  [REG_ADDR_WIDTH-1:0] ex_write_reg;

    wire                      mem_reg_write, mem_mem_to_reg, mem_branch, mem_mem_read, mem_mem_write, mem_alu_zero, mem_branch_ne;
    wire [ADDR_WIDTH-1:0]     mem_pc_branch;
    wire [DATA_WIDTH-1:0]     mem_alu_result, mem_write_data;
    wire [REG_ADDR_WIDTH-1:0] mem_write_reg;

    ex_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) dut (
        .clk(clk), .rst(rst), .flush(flush),
        .ex_reg_write(ex_reg_write), .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch(ex_branch), .ex_mem_read(ex_mem_read), .ex_mem_write(ex_mem_write),
        .ex_branch_ne(ex_branch_ne), .mem_branch_ne(mem_branch_ne),
        .ex_pc_branch(ex_pc_branch), .ex_alu_zero(ex_alu_zero),
        .ex_alu_result(ex_alu_result), .ex_write_data(ex_write_data), .ex_write_reg(ex_write_reg),
        .mem_reg_write(mem_reg_write), .mem_mem_to_reg(mem_mem_to_reg),
        .mem_branch(mem_branch), .mem_mem_read(mem_mem_read), .mem_mem_write(mem_mem_write),
        .mem_pc_branch(mem_pc_branch), .mem_alu_zero(mem_alu_zero),
        .mem_alu_result(mem_alu_result), .mem_write_data(mem_write_data), .mem_write_reg(mem_write_reg)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_ex_mem.vcd");
        $dumpvars(0, tb_ex_mem);

        $display("=== INICIANDO TESTBENCH DO REGISTRADOR EX/MEM ===");
        clk = 0; rst = 1; flush = 0;
        ex_reg_write = 1; ex_mem_to_reg = 0; ex_branch = 1; ex_mem_read = 0; ex_mem_write = 0;
        ex_pc_branch = 32'h0000_0028; ex_alu_zero = 1; ex_branch_ne = 1;
        ex_alu_result = 32'h0000_001E; ex_write_data = 32'h0000_0014; ex_write_reg = 5'd10;
        #12;

        if (mem_reg_write == 0 && mem_alu_result == 32'h0)
            $display("[PASS] Reset Assincrono: Saidas zeradas.");
        else
            $display("[FAIL] Reset Assincrono: Saidas incorretas!");

        rst = 0;
        @(posedge clk);
        #2;
        if (mem_reg_write == 1 && mem_branch == 1 && mem_alu_zero == 1 &&
            mem_pc_branch == 32'h0000_0028 && mem_alu_result == 32'h0000_001E && mem_write_reg == 5'd10 && mem_branch_ne == 1)
            $display("[PASS] Propagacao EX->MEM: ALU=%h, BranchTarget=%h, WriteReg=%0d",
                     mem_alu_result, mem_pc_branch, mem_write_reg);
        else
            $display("[FAIL] Propagacao EX->MEM: Valores incorretos!");

        flush = 1;
        @(posedge clk);
        #2;
        if (mem_reg_write == 0 && mem_branch == 0 && mem_mem_write == 0 && mem_branch_ne == 0)
            $display("[PASS] Flush Sincrono EX/MEM: Sinais limpos com sucesso.");
        else
            $display("[FAIL] Flush Sincrono EX/MEM: Falha ao limpar sinais!");

        $display("=== FIM DO TESTBENCH DO REGISTRADOR EX/MEM ===");
        $finish;
    end

endmodule
