module mips_monociclo #(
    parameter DATA_WIDTH     = 32,
    parameter ADDR_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5,
    parameter OPCODE_WIDTH   = 6,
    parameter FUNCT_WIDTH    = 6,
    parameter IMM_WIDTH      = 16,
    parameter TARGET_WIDTH   = 26,
    parameter ALU_OP_WIDTH   = 2,
    parameter ALU_CTRL_WIDTH = 4,
    parameter MEM_DEPTH      = 256
)(
    input  wire                  clk,
    input  wire                  rst,
    // Portas de saída de monitoramento/depuração para o FPGA e simulação
    output wire [ADDR_WIDTH-1:0] out_pc,
    output wire [DATA_WIDTH-1:0] out_alu_result,
    output wire [DATA_WIDTH-1:0] out_instruction
);

    localparam [ADDR_WIDTH-1:0] PC_INCREMENT = {{(ADDR_WIDTH-3){1'b0}}, 3'd4};

    // =========================================================================
    // 1. Barramentos do Program Counter (PC)
    // =========================================================================
    wire [ADDR_WIDTH-1:0] pc_current;
    wire [ADDR_WIDTH-1:0] pc_next;
    wire [ADDR_WIDTH-1:0] pc_plus4;
    wire [ADDR_WIDTH-1:0] pc_branch;
    wire [ADDR_WIDTH-1:0] pc_jump;
    wire [ADDR_WIDTH-1:0] pc_branch_candidate;

    // =========================================================================
    // 2. Fatiamento da Instrução MIPS
    // =========================================================================
    wire [DATA_WIDTH-1:0]   instruction;
    wire [OPCODE_WIDTH-1:0] opcode      = instruction[31:26];
    wire [REG_ADDR_WIDTH-1:0] rs        = instruction[25:21];
    wire [REG_ADDR_WIDTH-1:0] rt        = instruction[20:16];
    wire [REG_ADDR_WIDTH-1:0] rd        = instruction[15:11];
    wire [FUNCT_WIDTH-1:0]  funct       = instruction[5:0];
    wire [IMM_WIDTH-1:0]    imm16       = instruction[15:0];
    wire [TARGET_WIDTH-1:0] jump_target = instruction[25:0];

    // =========================================================================
    // 3. Sinais de Controle
    // =========================================================================
    wire                      reg_dst, branch, mem_read, mem_to_reg, mem_write, alu_src, reg_write, jump;
    wire [ALU_OP_WIDTH-1:0]   alu_op;
    wire [ALU_CTRL_WIDTH-1:0] alu_control;
    wire                      alu_zero;
    wire                      pc_src_branch;

    // =========================================================================
    // 4. Barramentos Internos de Dados
    // =========================================================================
    wire [REG_ADDR_WIDTH-1:0] write_reg;
    wire [DATA_WIDTH-1:0]     read_data1, read_data2;
    wire [DATA_WIDTH-1:0]     sign_ext_imm;
    wire [DATA_WIDTH-1:0]     shifted_imm;
    wire [DATA_WIDTH-1:0]     alu_src_b;
    wire [DATA_WIDTH-1:0]     alu_result;
    wire [DATA_WIDTH-1:0]     mem_read_data;
    wire [DATA_WIDTH-1:0]     reg_write_data;

    // =========================================================================
    // 5. Estágio de Busca de Instrução (IF) e Lógica de Próximo PC
    // =========================================================================

    // Registrador do Program Counter (PC)
    pc #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) pc_reg (
        .clk(clk),
        .rst(rst),
        .pc_next(pc_next),
        .pc_out(pc_current)
    );

    // Somador para PC + 4
    adder #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) adder_pc_plus4 (
        .a(pc_current),
        .b(PC_INCREMENT),
        .y(pc_plus4)
    );

    // Memória de Instruções
    instruction_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH)
    ) imem (
        .address(pc_current),
        .instruction(instruction)
    );

    // =========================================================================
    // 6. Estágio de Decodificação, Controle e Leitura de Registradores (ID)
    // =========================================================================

    // Unidade de Controle Principal
    control_unit #(
        .OPCODE_WIDTH(OPCODE_WIDTH),
        .ALU_OP_WIDTH(ALU_OP_WIDTH)
    ) ctrl (
        .opcode(opcode),
        .reg_dst(reg_dst),
        .branch(branch),
        .mem_read(mem_read),
        .mem_to_reg(mem_to_reg),
        .alu_op(alu_op),
        .mem_write(mem_write),
        .alu_src(alu_src),
        .reg_write(reg_write),
        .jump(jump)
    );

    // Multiplexador de seleção do registrador destino (rt ou rd)
    mux #(
        .DATA_WIDTH(REG_ADDR_WIDTH)
    ) mux_reg_dst (
        .in0(rt),
        .in1(rd),
        .sel(reg_dst),
        .out(write_reg)
    );

    // Banco de Registradores
    register_file #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(REG_ADDR_WIDTH)
    ) rf (
        .clk(clk),
        .rst(rst),
        .reg_write(reg_write),
        .read_reg1(rs),
        .read_reg2(rt),
        .write_reg(write_reg),
        .write_data(reg_write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // Extensor de Sinal (16 bits -> 32 bits)
    sign_extender #(
        .IN_WIDTH(IMM_WIDTH),
        .OUT_WIDTH(DATA_WIDTH)
    ) sign_ext (
        .in(imm16),
        .out(sign_ext_imm)
    );

    // =========================================================================
    // 7. Estágio de Execução e Cálculo de Endereços de Desvio/Salto (EX)
    // =========================================================================

    // Unidade de Controle da ALU
    alu_control_unit #(
        .ALU_OP_WIDTH(ALU_OP_WIDTH),
        .FUNCT_WIDTH(FUNCT_WIDTH),
        .ALU_CTRL_WIDTH(ALU_CTRL_WIDTH)
    ) alu_ctrl (
        .alu_op(alu_op),
        .funct(funct),
        .alu_control(alu_control)
    );

    // Multiplexador do segundo operando da ALU (read_data2 vs sign_ext_imm)
    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_alu_src (
        .in0(read_data2),
        .in1(sign_ext_imm),
        .sel(alu_src),
        .out(alu_src_b)
    );

    // Unidade Lógica e Aritmética (ALU)
    alu #(
        .DATA_WIDTH(DATA_WIDTH),
        .CTRL_WIDTH(ALU_CTRL_WIDTH)
    ) alu_unit (
        .a(read_data1),
        .b(alu_src_b),
        .alu_control(alu_control),
        .result(alu_result),
        .zero(alu_zero)
    );

    // Deslocador à esquerda de 2 bits para o offset de Branch
    shift_left_2 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SHIFT_AMOUNT(2)
    ) sl2_branch (
        .in(sign_ext_imm),
        .out(shifted_imm)
    );

    // Somador de endereço de Branch: PC + 4 + (sign_ext_imm << 2)
    adder #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) adder_branch (
        .a(pc_plus4),
        .b(shifted_imm),
        .y(pc_branch)
    );

    // Endereço de Jump: { (PC+4)[31:28], target[25:0], 2'b00 }
    assign pc_jump = {pc_plus4[ADDR_WIDTH-1:28], jump_target, 2'b00};

    // Seleção de desvio condicional (Branch AND Zero)
    assign pc_src_branch = branch & alu_zero;

    // Multiplexador de Branch (PC + 4 vs PC_Branch)
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_branch (
        .in0(pc_plus4),
        .in1(pc_branch),
        .sel(pc_src_branch),
        .out(pc_branch_candidate)
    );

    // Multiplexador de Jump (Saída do Mux de Branch vs PC_Jump)
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_jump (
        .in0(pc_branch_candidate),
        .in1(pc_jump),
        .sel(jump),
        .out(pc_next)
    );

    // =========================================================================
    // 8. Estágio de Acesso à Memória de Dados (MEM) e Escrita (WB)
    // =========================================================================

    // Memória de Dados
    data_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH)
    ) dmem (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(alu_result),
        .write_data(read_data2),
        .read_data(mem_read_data)
    );

    // Multiplexador de Write-Back (Resultado da ALU vs Dado da Memória)
    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_mem_to_reg (
        .in0(alu_result),
        .in1(mem_read_data),
        .sel(mem_to_reg),
        .out(reg_write_data)
    );

    // =========================================================================
    // 9. Ligação das Portas de Saída para Depuração e Síntese
    // =========================================================================
    assign out_pc          = pc_current;
    assign out_alu_result  = alu_result;
    assign out_instruction = instruction;

endmodule
