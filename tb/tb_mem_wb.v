`timescale 1ns / 1ps

module tb_mem_wb;

    parameter DATA_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;

    reg                       clk, rst;
    reg                       mem_reg_write, mem_mem_to_reg;
    reg  [DATA_WIDTH-1:0]     mem_read_data, mem_alu_result;
    reg  [REG_ADDR_WIDTH-1:0] mem_write_reg;

    wire                      wb_reg_write, wb_mem_to_reg;
    wire [DATA_WIDTH-1:0]     wb_read_data, wb_alu_result;
    wire [REG_ADDR_WIDTH-1:0] wb_write_reg;

    mem_wb #(
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) dut (
        .clk(clk), .rst(rst),
        .mem_reg_write(mem_reg_write), .mem_mem_to_reg(mem_mem_to_reg),
        .mem_read_data(mem_read_data), .mem_alu_result(mem_alu_result), .mem_write_reg(mem_write_reg),
        .wb_reg_write(wb_reg_write), .wb_mem_to_reg(wb_mem_to_reg),
        .wb_read_data(wb_read_data), .wb_alu_result(wb_alu_result), .wb_write_reg(wb_write_reg)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_mem_wb.vcd");
        $dumpvars(0, tb_mem_wb);

        $display("=== INICIANDO TESTBENCH DO REGISTRADOR MEM/WB ===");
        clk = 0; rst = 1;
        mem_reg_write = 1; mem_mem_to_reg = 1;
        mem_read_data = 32'h0000_001E; mem_alu_result = 32'h0000_0000; mem_write_reg = 5'd12;
        #12;

        if (wb_reg_write == 0 && wb_read_data == 32'h0)
            $display("[PASS] Reset Assincrono: Saidas MEM/WB zeradas.");
        else
            $display("[FAIL] Reset Assincrono: Saidas incorretas!");

        rst = 0;
        @(posedge clk);
        #2;
        if (wb_reg_write == 1 && wb_mem_to_reg == 1 &&
            wb_read_data == 32'h0000_001E && wb_write_reg == 5'd12)
            $display("[PASS] Propagacao MEM->WB: ReadData=%h, WriteReg=%0d, RegWrite=%b",
                     wb_read_data, wb_write_reg, wb_reg_write);
        else
            $display("[FAIL] Propagacao MEM->WB: Valores divergentes!");

        $display("=== FIM DO TESTBENCH DO REGISTRADOR MEM/WB ===");
        $finish;
    end

endmodule
