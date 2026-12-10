`timescale 1ns / 1ps

module tb_id_ex;

    parameter DATA_WIDTH     = 32;
    parameter ADDR_WIDTH     = 32;
    parameter REG_ADDR_WIDTH = 5;
    parameter ALU_OP_WIDTH   = 2;
    parameter SHAMT_WIDTH    = 5;
    parameter FUNCT_WIDTH    = 6;

    reg                       clk, rst, flush;
    reg                       id_reg_write, id_mem_to_reg, id_branch, id_mem_read, id_mem_write, id_reg_dst, id_alu_src, id_branch_ne, id_jal;
    reg  [ALU_OP_WIDTH-1:0]   id_alu_op;
    reg  [ADDR_WIDTH-1:0]     id_pc_plus4;
    reg  [DATA_WIDTH-1:0]     id_read_data1, id_read_data2, id_sign_ext_imm;
    reg  [REG_ADDR_WIDTH-1:0] id_rs, id_rt, id_rd;
    reg  [SHAMT_WIDTH-1:0]    id_shamt;
    reg  [FUNCT_WIDTH-1:0]    id_funct;

    wire                      ex_reg_write, ex_mem_to_reg, ex_branch, ex_mem_read, ex_mem_write, ex_reg_dst, ex_alu_src, ex_branch_ne, ex_jal;
    wire [ALU_OP_WIDTH-1:0]   ex_alu_op;
    wire [ADDR_WIDTH-1:0]     ex_pc_plus4;
    wire [DATA_WIDTH-1:0]     ex_read_data1, ex_read_data2, ex_sign_ext_imm;
    wire [REG_ADDR_WIDTH-1:0] ex_rs, ex_rt, ex_rd;
    wire [SHAMT_WIDTH-1:0]    ex_shamt;
    wire [FUNCT_WIDTH-1:0]    ex_funct;

    id_ex #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .ALU_OP_WIDTH(ALU_OP_WIDTH),
        .SHAMT_WIDTH(SHAMT_WIDTH),
        .FUNCT_WIDTH(FUNCT_WIDTH)
    ) dut (
        .clk(clk), .rst(rst), .flush(flush),
        .id_reg_write(id_reg_write), .id_mem_to_reg(id_mem_to_reg),
        .id_branch(id_branch), .id_mem_read(id_mem_read), .id_mem_write(id_mem_write),
        .id_reg_dst(id_reg_dst), .id_alu_src(id_alu_src), .id_alu_op(id_alu_op),
        .id_pc_plus4(id_pc_plus4), .id_read_data1(id_read_data1), .id_read_data2(id_read_data2),
        .id_sign_ext_imm(id_sign_ext_imm), .id_rs(id_rs), .id_rt(id_rt), .id_rd(id_rd),
        .id_shamt(id_shamt), .id_funct(id_funct),
        .id_branch_ne(id_branch_ne), .id_jal(id_jal),
        .ex_branch_ne(ex_branch_ne), .ex_jal(ex_jal),
        .ex_reg_write(ex_reg_write), .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch(ex_branch), .ex_mem_read(ex_mem_read), .ex_mem_write(ex_mem_write),
        .ex_reg_dst(ex_reg_dst), .ex_alu_src(ex_alu_src), .ex_alu_op(ex_alu_op),
        .ex_pc_plus4(ex_pc_plus4), .ex_read_data1(ex_read_data1), .ex_read_data2(ex_read_data2),
        .ex_sign_ext_imm(ex_sign_ext_imm), .ex_rs(ex_rs), .ex_rt(ex_rt), .ex_rd(ex_rd),
        .ex_shamt(ex_shamt), .ex_funct(ex_funct)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim_tb_id_ex.vcd");
        $dumpvars(0, tb_id_ex);

        $display("=== INICIANDO TESTBENCH DO REGISTRADOR ID/EX ===");
        clk = 0; rst = 1; flush = 0;
        id_reg_write = 1; id_mem_to_reg = 0; id_branch = 0; id_mem_read = 0; id_mem_write = 0;
        id_reg_dst = 1; id_alu_src = 0; id_alu_op = 2'b10;
        id_branch_ne = 1; id_jal = 1;
        id_pc_plus4 = 32'h0000_0008;
        id_read_data1 = 32'h0000_000A; id_read_data2 = 32'h0000_0014; id_sign_ext_imm = 32'h0000_0000;
        id_rs = 5'd8; id_rt = 5'd9; id_rd = 5'd10; id_shamt = 5'd0; id_funct = 6'b100000;
        #12;

        // 1. Verificação de Reset
        if (ex_reg_write == 0 && ex_read_data1 == 32'h0 && ex_rd == 5'd0)
            $display("[PASS] Reset Assincrono: Controles e dados zerados.");
        else
            $display("[FAIL] Reset Assincrono: Falha ao zerar sinais!");

        // 2. Propagação normal de sinais de controle e dados
        rst = 0;
        @(posedge clk);
        #2;
        if (ex_reg_write == 1 && ex_reg_dst == 1 && ex_alu_op == 2'b10 &&
            ex_read_data1 == 32'h0000_000A && ex_read_data2 == 32'h0000_0014 &&
            ex_rs == 5'd8 && ex_rt == 5'd9 && ex_rd == 5'd10 && ex_funct == 6'b100000 &&
            ex_branch_ne == 1 && ex_jal == 1)
            $display("[PASS] Propagacao ID->EX: rs=%0d, rt=%0d, rd=%0d, A=%0d, B=%0d",
                     ex_rs, ex_rt, ex_rd, ex_read_data1, ex_read_data2);
        else
            $display("[FAIL] Propagacao ID->EX: Sinais divergentes!");

        // 3. Inserção de bolha (flush = 1)
        flush = 1;
        @(posedge clk);
        #2;
        if (ex_reg_write == 0 && ex_mem_write == 0 && ex_mem_read == 0 && ex_branch == 0 &&
            ex_branch_ne == 0 && ex_jal == 0)
            $display("[PASS] Flush/Bolha ID/EX: Todos os sinais de controle anulados.");
        else
            $display("[FAIL] Flush/Bolha ID/EX: Controles permaneceram ativos!");

        $display("=== FIM DO TESTBENCH DO REGISTRADOR ID/EX ===");
        $finish;
    end

endmodule
