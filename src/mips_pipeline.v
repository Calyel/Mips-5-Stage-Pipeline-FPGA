module mips_pipeline #(
    parameter DATA_WIDTH     = 32,
    parameter ADDR_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5,
    parameter OPCODE_WIDTH   = 6,
    parameter FUNCT_WIDTH    = 6,
    parameter SHAMT_WIDTH    = 5,
    parameter IMM_WIDTH      = 16,
    parameter TARGET_WIDTH   = 26,
    parameter ALU_OP_WIDTH   = 2,
    parameter ALU_CTRL_WIDTH = 4,
    parameter FWD_WIDTH      = 2,
    parameter MEM_DEPTH          = 256,
    parameter INIT_SORT          = 1,
    parameter ENABLE_HAZARD_CTRL = 1
)(
    input  wire                      clk,
    input  wire                      rst,
    // Portas de monitoramento/depuração dos 5 estágios para síntese em FPGA e testbenches
    output wire [ADDR_WIDTH-1:0]     out_if_pc,
    output wire [DATA_WIDTH-1:0]     out_if_instruction,
    output wire [DATA_WIDTH-1:0]     out_id_instruction,
    output wire [DATA_WIDTH-1:0]     out_ex_alu_result,
    output wire [DATA_WIDTH-1:0]     out_mem_alu_result,
    output wire [DATA_WIDTH-1:0]     out_wb_write_data,
    output wire [REG_ADDR_WIDTH-1:0] out_wb_write_reg,
    output wire                      out_wb_reg_write,
    output wire                      out_stall,
    output wire                      out_flush,
    output wire [FWD_WIDTH-1:0]      out_forward_a,
    output wire [FWD_WIDTH-1:0]      out_forward_b,
    // Portas de inspeção não-intrusiva de registradores e memória de dados (embarque FPGA DE2-115)
    input  wire [REG_ADDR_WIDTH-1:0] dbg_reg_addr,
    output wire [DATA_WIDTH-1:0]     dbg_reg_data,
    input  wire [ADDR_WIDTH-1:0]     dbg_mem_addr,
    output wire [DATA_WIDTH-1:0]     dbg_mem_data,
    output wire [DATA_WIDTH-1:0]     dbg_v0,
    output wire [DATA_WIDTH-1:0]     dbg_v1,
    output wire [DATA_WIDTH-1:0]     dbg_v2,
    output wire [DATA_WIDTH-1:0]     dbg_v3,
    output wire [DATA_WIDTH-1:0]     dbg_v4
);

    localparam [ADDR_WIDTH-1:0]     PC_INCREMENT = {{(ADDR_WIDTH-3){1'b0}}, 3'd4};
    localparam [ALU_CTRL_WIDTH-1:0] ALU_SLL_CTRL = 4'b1000;
    localparam [ALU_CTRL_WIDTH-1:0] ALU_JR_CTRL  = 4'b1001;
    localparam [REG_ADDR_WIDTH-1:0] RA_REG_ADDR  = {REG_ADDR_WIDTH{1'b1}}; // Registrador $ra ($31)

    // =========================================================================
    // 1. Sinais do Estágio IF (Instruction Fetch)
    // =========================================================================
    wire [ADDR_WIDTH-1:0] if_pc_current;
    wire [ADDR_WIDTH-1:0] if_pc_next;
    wire [ADDR_WIDTH-1:0] if_pc_plus4;
    wire [ADDR_WIDTH-1:0] pc_after_jump;
    wire [ADDR_WIDTH-1:0] pc_after_jr;
    wire [ADDR_WIDTH-1:0] pc_target;
    wire [DATA_WIDTH-1:0] if_instruction;

    // =========================================================================
    // 2. Sinais do Estágio ID (Instruction Decode & Register File Read)
    // =========================================================================
    wire [ADDR_WIDTH-1:0]     id_pc_plus4;
    wire [DATA_WIDTH-1:0]     id_instruction;
    wire [OPCODE_WIDTH-1:0]   id_opcode      = id_instruction[31:26];
    wire [REG_ADDR_WIDTH-1:0] id_rs          = id_instruction[25:21];
    wire [REG_ADDR_WIDTH-1:0] id_rt          = id_instruction[20:16];
    wire [REG_ADDR_WIDTH-1:0] id_rd          = id_instruction[15:11];
    wire [SHAMT_WIDTH-1:0]    id_shamt       = id_instruction[10:6];
    wire [FUNCT_WIDTH-1:0]    id_funct       = id_instruction[5:0];
    wire [IMM_WIDTH-1:0]      id_imm16       = id_instruction[15:0];
    wire [TARGET_WIDTH-1:0]   id_jump_target = id_instruction[25:0];

    wire                      id_reg_dst, id_branch, id_branch_ne, id_mem_read, id_mem_to_reg;
    wire                      id_mem_write, id_alu_src, id_reg_write_raw, id_jump, id_jal;
    wire                      id_reg_write;
    wire [ALU_OP_WIDTH-1:0]   id_alu_op;
    wire [DATA_WIDTH-1:0]     id_read_data1, id_read_data2;
    wire [DATA_WIDTH-1:0]     id_sign_ext_imm;
    wire [ADDR_WIDTH-1:0]     id_pc_jump;

    // =========================================================================
    // 3. Sinais de Controle de Hazards (Stall e Flush)
    // =========================================================================
    wire pc_stall;
    wire if_id_stall;
    wire if_id_flush;
    wire id_ex_flush;
    wire ex_mem_flush;

    // =========================================================================
    // 4. Sinais do Estágio EX (Execute & Forwarding)
    // =========================================================================
    wire                      ex_reg_write, ex_mem_to_reg;
    wire                      ex_branch, ex_branch_ne, ex_mem_read, ex_mem_write;
    wire                      ex_reg_dst, ex_alu_src, ex_jal;
    wire                      ex_reg_write_eff;
    wire [ALU_OP_WIDTH-1:0]   ex_alu_op;
    wire [ADDR_WIDTH-1:0]     ex_pc_plus4;
    wire [DATA_WIDTH-1:0]     ex_read_data1, ex_read_data2;
    wire [DATA_WIDTH-1:0]     ex_sign_ext_imm;
    wire [REG_ADDR_WIDTH-1:0] ex_rs, ex_rt, ex_rd;
    wire [SHAMT_WIDTH-1:0]    ex_shamt;
    wire [FUNCT_WIDTH-1:0]    ex_funct;

    wire [FWD_WIDTH-1:0]      forward_a, forward_b;
    wire [DATA_WIDTH-1:0]     ex_forwarded_a, ex_forwarded_b;
    wire [DATA_WIDTH-1:0]     ex_shamt_ext;
    wire [DATA_WIDTH-1:0]     ex_alu_in_a, ex_alu_in_b;
    wire [ALU_CTRL_WIDTH-1:0] ex_alu_control;
    wire                      ex_is_sll;
    wire                      ex_is_jr;
    wire [DATA_WIDTH-1:0]     ex_alu_result;
    wire [DATA_WIDTH-1:0]     ex_exec_result;
    wire                      ex_alu_zero;
    wire [REG_ADDR_WIDTH-1:0] ex_write_reg_base;
    wire [REG_ADDR_WIDTH-1:0] ex_write_reg;
    wire [DATA_WIDTH-1:0]     ex_shifted_imm;
    wire [ADDR_WIDTH-1:0]     ex_pc_branch;

    // =========================================================================
    // 5. Sinais do Estágio MEM (Memory Access & Branch Resolution)
    // =========================================================================
    wire                      mem_reg_write, mem_mem_to_reg;
    wire                      mem_branch, mem_branch_ne, mem_mem_read, mem_mem_write;
    wire [ADDR_WIDTH-1:0]     mem_pc_branch;
    wire                      mem_alu_zero;
    wire [DATA_WIDTH-1:0]     mem_alu_result;
    wire [DATA_WIDTH-1:0]     mem_write_data;
    wire [REG_ADDR_WIDTH-1:0] mem_write_reg;
    wire                      mem_branch_cond;
    wire                      mem_pc_src_branch;
    wire [DATA_WIDTH-1:0]     mem_read_data;

    // =========================================================================
    // 6. Sinais do Estágio WB (Write-Back)
    // =========================================================================
    wire                      wb_reg_write, wb_mem_to_reg;
    wire [DATA_WIDTH-1:0]     wb_read_data;
    wire [DATA_WIDTH-1:0]     wb_alu_result;
    wire [REG_ADDR_WIDTH-1:0] wb_write_reg;
    wire [DATA_WIDTH-1:0]     wb_write_data;

    // =========================================================================
    // ESTÁGIO 1: IF (Instruction Fetch)
    // Hierarquia de prioridade do próximo PC por antiguidade da instrução:
    //   1º (mais antigo) : Branch tomado (beq/bne) resolvido em MEM
    //   2º               : Jump Register (jr) resolvido em EX com Forwarding
    //   3º               : Jump incondicional (j/jal) decodificado em ID
    //   4º (padrão)      : Sequencial (PC + 4) em IF
    // =========================================================================

    // Seleção entre PC+4 e endereço de Jump (j / jal) decodificado em ID
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_pc_jump (
        .in0(if_pc_plus4),
        .in1(id_pc_jump),
        .sel(id_jump),
        .out(pc_after_jump)
    );

    // Seleção prioritária para Jump Register (jr rs) resolvido no estágio EX
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_pc_jr (
        .in0(pc_after_jump),
        .in1(ex_forwarded_a),
        .sel(ex_is_jr),
        .out(pc_after_jr)
    );

    // Seleção prioritária para Branch tomado (beq / bne) no estágio MEM
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_pc_branch (
        .in0(pc_after_jr),
        .in1(mem_pc_branch),
        .sel(mem_pc_src_branch),
        .out(pc_target)
    );

    // Multiplexador de Stall do PC (congela o PC quando pc_stall = 1)
    mux #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) mux_pc_stall (
        .in0(pc_target),
        .in1(if_pc_current),
        .sel(pc_stall),
        .out(if_pc_next)
    );

    // Registrador do Program Counter (PC)
    pc #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) pc_reg (
        .clk(clk),
        .rst(rst),
        .pc_next(if_pc_next),
        .pc_out(if_pc_current)
    );

    // Somador PC + 4
    adder #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) adder_if_pc_plus4 (
        .a(if_pc_current),
        .b(PC_INCREMENT),
        .y(if_pc_plus4)
    );

    // Memória de Instruções
    instruction_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH),
        .INIT_SORT(INIT_SORT)
    ) imem (
        .address(if_pc_current),
        .instruction(if_instruction)
    );

    // Barreira de Pipeline IF/ID
    if_id #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) pipe_if_id (
        .clk(clk),
        .rst(rst),
        .stall(if_id_stall),
        .flush(if_id_flush),
        .if_pc_plus4(if_pc_plus4),
        .if_instruction(if_instruction),
        .id_pc_plus4(id_pc_plus4),
        .id_instruction(id_instruction)
    );

    // =========================================================================
    // ESTÁGIO 2: ID (Instruction Decode & Register Fetch)
    // =========================================================================

    // Unidade de Controle Principal
    control_unit #(
        .OPCODE_WIDTH(OPCODE_WIDTH),
        .ALU_OP_WIDTH(ALU_OP_WIDTH)
    ) ctrl (
        .opcode(id_opcode),
        .reg_dst(id_reg_dst),
        .branch(id_branch),
        .branch_ne(id_branch_ne),
        .mem_read(id_mem_read),
        .mem_to_reg(id_mem_to_reg),
        .alu_op(id_alu_op),
        .mem_write(id_mem_write),
        .alu_src(id_alu_src),
        .reg_write(id_reg_write_raw),
        .jump(id_jump),
        .jal(id_jal)
    );

    // Evita que uma bolha/NOP (32'h00000000) propague sinal reg_write=1
    assign id_reg_write = (id_instruction == {DATA_WIDTH{1'b0}}) ? 1'b0 : id_reg_write_raw;

    // Cálculo do endereço de Jump (j / jal) no estágio ID: { id_pc_plus4[31:28], target[25:0], 2'b00 }
    assign id_pc_jump = {id_pc_plus4[ADDR_WIDTH-1:28], id_jump_target, 2'b00};

    // Banco de Registradores (Leitura em ID, Escrita vinda de WB com bypass interno WB->ID)
    register_file #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(REG_ADDR_WIDTH)
    ) rf (
        .clk(clk),
        .rst(rst),
        .reg_write(wb_reg_write),
        .read_reg1(id_rs),
        .read_reg2(id_rt),
        .write_reg(wb_write_reg),
        .write_data(wb_write_data),
        .read_data1(id_read_data1),
        .read_data2(id_read_data2),
        .dbg_reg_addr(dbg_reg_addr),
        .dbg_reg_data(dbg_reg_data)
    );

    // Extensor de Sinal (16 -> 32 bits)
    sign_extender #(
        .IN_WIDTH(IMM_WIDTH),
        .OUT_WIDTH(DATA_WIDTH)
    ) sign_ext (
        .in(id_imm16),
        .out(id_sign_ext_imm)
    );

    // Unidade de Detecção de Hazards (Load-Use Stall e Control Flush para beq, bne, jr, j, jal)
    // Quando ENABLE_HAZARD_CTRL == 0 (3ª Entrega conceitual sem tratamento), stalls e flushes são desativados.
    wire raw_pc_stall, raw_if_id_stall, raw_if_id_flush, raw_id_ex_flush, raw_ex_mem_flush;

    hazard_detection_unit #(
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) hazard_unit (
        .id_rs(id_rs),
        .id_rt(id_rt),
        .ex_rt(ex_rt),
        .ex_mem_read(ex_mem_read),
        .branch_taken(mem_pc_src_branch),
        .ex_jr(ex_is_jr),
        .id_jump(id_jump),
        .pc_stall(raw_pc_stall),
        .if_id_stall(raw_if_id_stall),
        .if_id_flush(raw_if_id_flush),
        .id_ex_flush(raw_id_ex_flush),
        .ex_mem_flush(raw_ex_mem_flush)
    );

    assign pc_stall     = (ENABLE_HAZARD_CTRL != 0) ? raw_pc_stall     : 1'b0;
    assign if_id_stall  = (ENABLE_HAZARD_CTRL != 0) ? raw_if_id_stall  : 1'b0;
    assign if_id_flush  = (ENABLE_HAZARD_CTRL != 0) ? raw_if_id_flush  : 1'b0;
    assign id_ex_flush  = (ENABLE_HAZARD_CTRL != 0) ? raw_id_ex_flush  : 1'b0;
    assign ex_mem_flush = (ENABLE_HAZARD_CTRL != 0) ? raw_ex_mem_flush : 1'b0;

    // Barreira de Pipeline ID/EX
    id_ex #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .ALU_OP_WIDTH(ALU_OP_WIDTH),
        .SHAMT_WIDTH(SHAMT_WIDTH),
        .FUNCT_WIDTH(FUNCT_WIDTH)
    ) pipe_id_ex (
        .clk(clk),
        .rst(rst),
        .flush(id_ex_flush),
        .id_reg_write(id_reg_write),
        .id_mem_to_reg(id_mem_to_reg),
        .id_branch(id_branch),
        .id_branch_ne(id_branch_ne),
        .id_mem_read(id_mem_read),
        .id_mem_write(id_mem_write),
        .id_reg_dst(id_reg_dst),
        .id_alu_src(id_alu_src),
        .id_jal(id_jal),
        .id_alu_op(id_alu_op),
        .id_pc_plus4(id_pc_plus4),
        .id_read_data1(id_read_data1),
        .id_read_data2(id_read_data2),
        .id_sign_ext_imm(id_sign_ext_imm),
        .id_rs(id_rs),
        .id_rt(id_rt),
        .id_rd(id_rd),
        .id_shamt(id_shamt),
        .id_funct(id_funct),
        .ex_reg_write(ex_reg_write),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch(ex_branch),
        .ex_branch_ne(ex_branch_ne),
        .ex_mem_read(ex_mem_read),
        .ex_mem_write(ex_mem_write),
        .ex_reg_dst(ex_reg_dst),
        .ex_alu_src(ex_alu_src),
        .ex_jal(ex_jal),
        .ex_alu_op(ex_alu_op),
        .ex_pc_plus4(ex_pc_plus4),
        .ex_read_data1(ex_read_data1),
        .ex_read_data2(ex_read_data2),
        .ex_sign_ext_imm(ex_sign_ext_imm),
        .ex_rs(ex_rs),
        .ex_rt(ex_rt),
        .ex_rd(ex_rd),
        .ex_shamt(ex_shamt),
        .ex_funct(ex_funct)
    );

    // =========================================================================
    // ESTÁGIO 3: EX (Execute, Address Calculation & Forwarding)
    // =========================================================================

    // Unidade de Encaminhamento (Forwarding Unit)
    wire [FWD_WIDTH-1:0] raw_forward_a, raw_forward_b;

    forwarding_unit #(
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH),
        .FWD_WIDTH(FWD_WIDTH)
    ) fwd_unit (
        .ex_rs(ex_rs),
        .ex_rt(ex_rt),
        .mem_write_reg(mem_write_reg),
        .mem_reg_write(mem_reg_write),
        .wb_write_reg(wb_write_reg),
        .wb_reg_write(wb_reg_write),
        .forward_a(raw_forward_a),
        .forward_b(raw_forward_b)
    );

    assign forward_a = (ENABLE_HAZARD_CTRL != 0) ? raw_forward_a : {FWD_WIDTH{1'b0}};
    assign forward_b = (ENABLE_HAZARD_CTRL != 0) ? raw_forward_b : {FWD_WIDTH{1'b0}};

    // Multiplexador 3:1 para encaminhamento do Operando A (rs)
    mux3 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SEL_WIDTH(FWD_WIDTH)
    ) mux_fwd_a (
        .in0(ex_read_data1),
        .in1(wb_write_data),
        .in2(mem_alu_result),
        .sel(forward_a),
        .out(ex_forwarded_a)
    );

    // Multiplexador 3:1 para encaminhamento do Operando B (rt)
    mux3 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SEL_WIDTH(FWD_WIDTH)
    ) mux_fwd_b (
        .in0(ex_read_data2),
        .in1(wb_write_data),
        .in2(mem_alu_result),
        .sel(forward_b),
        .out(ex_forwarded_b)
    );

    // Unidade de Controle da ALU
    alu_control_unit #(
        .ALU_OP_WIDTH(ALU_OP_WIDTH),
        .FUNCT_WIDTH(FUNCT_WIDTH),
        .ALU_CTRL_WIDTH(ALU_CTRL_WIDTH)
    ) alu_ctrl (
        .alu_op(ex_alu_op),
        .funct(ex_funct),
        .alu_control(ex_alu_control)
    );

    // Decodificação em EX de SLL e JR
    assign ex_is_sll       = (ex_alu_control == ALU_SLL_CTRL);
    assign ex_is_jr        = (ex_alu_control == ALU_JR_CTRL);
    assign ex_reg_write_eff = ex_reg_write & ~ex_is_jr;
    assign ex_shamt_ext    = {{(DATA_WIDTH-SHAMT_WIDTH){1'b0}}, ex_shamt};

    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_alu_in_a (
        .in0(ex_forwarded_a),
        .in1(ex_shamt_ext),
        .sel(ex_is_sll),
        .out(ex_alu_in_a)
    );

    // Multiplexador 2:1 para seleção entre Operando B encaminhado e imediato estendido
    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_alu_src (
        .in0(ex_forwarded_b),
        .in1(ex_sign_ext_imm),
        .sel(ex_alu_src),
        .out(ex_alu_in_b)
    );

    // Unidade Lógica e Aritmética (ALU)
    alu #(
        .DATA_WIDTH(DATA_WIDTH),
        .CTRL_WIDTH(ALU_CTRL_WIDTH)
    ) alu_unit (
        .a(ex_alu_in_a),
        .b(ex_alu_in_b),
        .alu_control(ex_alu_control),
        .result(ex_alu_result),
        .zero(ex_alu_zero)
    );

    // Seleção do valor propagado para EX/MEM (resultado da ALU ou endereço de retorno PC+4 em jal)
    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_exec_result (
        .in0(ex_alu_result),
        .in1(ex_pc_plus4),
        .sel(ex_jal),
        .out(ex_exec_result)
    );

    // Multiplexador 2:1 para seleção do registrador destino (rt ou rd) e override $ra ($31) em jal
    mux #(
        .DATA_WIDTH(REG_ADDR_WIDTH)
    ) mux_reg_dst (
        .in0(ex_rt),
        .in1(ex_rd),
        .sel(ex_reg_dst),
        .out(ex_write_reg_base)
    );

    mux #(
        .DATA_WIDTH(REG_ADDR_WIDTH)
    ) mux_reg_jal (
        .in0(ex_write_reg_base),
        .in1(RA_REG_ADDR),
        .sel(ex_jal),
        .out(ex_write_reg)
    );

    // Cálculo do endereço de Branch no estágio EX: ex_pc_plus4 + (ex_sign_ext_imm << 2)
    shift_left_2 #(
        .DATA_WIDTH(DATA_WIDTH),
        .SHIFT_AMOUNT(2)
    ) sl2_branch (
        .in(ex_sign_ext_imm),
        .out(ex_shifted_imm)
    );

    adder #(
        .DATA_WIDTH(ADDR_WIDTH)
    ) adder_branch (
        .a(ex_pc_plus4),
        .b(ex_shifted_imm),
        .y(ex_pc_branch)
    );

    // Barreira de Pipeline EX/MEM
    ex_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) pipe_ex_mem (
        .clk(clk),
        .rst(rst),
        .flush(ex_mem_flush),
        .ex_reg_write(ex_reg_write_eff),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_branch(ex_branch),
        .ex_branch_ne(ex_branch_ne),
        .ex_mem_read(ex_mem_read),
        .ex_mem_write(ex_mem_write),
        .ex_pc_branch(ex_pc_branch),
        .ex_alu_zero(ex_alu_zero),
        .ex_alu_result(ex_exec_result),
        .ex_write_data(ex_forwarded_b),
        .ex_write_reg(ex_write_reg),
        .mem_reg_write(mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_branch(mem_branch),
        .mem_branch_ne(mem_branch_ne),
        .mem_mem_read(mem_mem_read),
        .mem_mem_write(mem_mem_write),
        .mem_pc_branch(mem_pc_branch),
        .mem_alu_zero(mem_alu_zero),
        .mem_alu_result(mem_alu_result),
        .mem_write_data(mem_write_data),
        .mem_write_reg(mem_write_reg)
    );

    // =========================================================================
    // ESTÁGIO 4: MEM (Memory Access & Branch Decision: beq / bne)
    // =========================================================================

    assign mem_branch_cond   = mem_branch_ne ? ~mem_alu_zero : mem_alu_zero;
    assign mem_pc_src_branch = mem_branch & mem_branch_cond;

    // Memória de Dados
    data_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .MEM_DEPTH(MEM_DEPTH),
        .INIT_SORT(INIT_SORT)
    ) dmem (
        .clk(clk),
        .rst(rst),
        .mem_read(mem_mem_read),
        .mem_write(mem_mem_write),
        .address(mem_alu_result),
        .write_data(mem_write_data),
        .read_data(mem_read_data),
        .dbg_mem_addr(dbg_mem_addr),
        .dbg_mem_data(dbg_mem_data),
        .dbg_v0(dbg_v0),
        .dbg_v1(dbg_v1),
        .dbg_v2(dbg_v2),
        .dbg_v3(dbg_v3),
        .dbg_v4(dbg_v4)
    );

    // Barreira de Pipeline MEM/WB
    mem_wb #(
        .DATA_WIDTH(DATA_WIDTH),
        .REG_ADDR_WIDTH(REG_ADDR_WIDTH)
    ) pipe_mem_wb (
        .clk(clk),
        .rst(rst),
        .mem_reg_write(mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_read_data(mem_read_data),
        .mem_alu_result(mem_alu_result),
        .mem_write_reg(mem_write_reg),
        .wb_reg_write(wb_reg_write),
        .wb_mem_to_reg(wb_mem_to_reg),
        .wb_read_data(wb_read_data),
        .wb_alu_result(wb_alu_result),
        .wb_write_reg(wb_write_reg)
    );

    // =========================================================================
    // ESTÁGIO 5: WB (Write-Back)
    // =========================================================================

    mux #(
        .DATA_WIDTH(DATA_WIDTH)
    ) mux_mem_to_reg (
        .in0(wb_alu_result),
        .in1(wb_read_data),
        .sel(wb_mem_to_reg),
        .out(wb_write_data)
    );

    // =========================================================================
    // 7. Saídas de Monitoramento / Depuração
    // =========================================================================
    assign out_if_pc          = if_pc_current;
    assign out_if_instruction = if_instruction;
    assign out_id_instruction = id_instruction;
    assign out_ex_alu_result  = ex_exec_result;
    assign out_mem_alu_result = mem_alu_result;
    assign out_wb_write_data  = wb_write_data;
    assign out_wb_write_reg   = wb_write_reg;
    assign out_wb_reg_write   = wb_reg_write;
    assign out_stall          = pc_stall;
    assign out_flush          = if_id_flush | id_ex_flush | ex_mem_flush;
    assign out_forward_a      = forward_a;
    assign out_forward_b      = forward_b;

endmodule
