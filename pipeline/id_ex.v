module id_ex #(
    parameter DATA_WIDTH     = 32,
    parameter ADDR_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5,
    parameter ALU_OP_WIDTH   = 2,
    parameter SHAMT_WIDTH    = 5,
    parameter FUNCT_WIDTH    = 6
)(
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      flush,
    // Sinais de controle de entrada (gerados no estágio ID)
    input  wire                      id_reg_write,
    input  wire                      id_mem_to_reg,
    input  wire                      id_branch,
    input  wire                      id_branch_ne,
    input  wire                      id_mem_read,
    input  wire                      id_mem_write,
    input  wire                      id_reg_dst,
    input  wire                      id_alu_src,
    input  wire                      id_jal,
    input  wire [ALU_OP_WIDTH-1:0]   id_alu_op,
    // Barramentos de dados e endereços de entrada (estágio ID)
    input  wire [ADDR_WIDTH-1:0]     id_pc_plus4,
    input  wire [DATA_WIDTH-1:0]     id_read_data1,
    input  wire [DATA_WIDTH-1:0]     id_read_data2,
    input  wire [DATA_WIDTH-1:0]     id_sign_ext_imm,
    input  wire [REG_ADDR_WIDTH-1:0] id_rs,
    input  wire [REG_ADDR_WIDTH-1:0] id_rt,
    input  wire [REG_ADDR_WIDTH-1:0] id_rd,
    input  wire [SHAMT_WIDTH-1:0]    id_shamt,
    input  wire [FUNCT_WIDTH-1:0]    id_funct,
    // Sinais de controle de saída (propagados ao estágio EX)
    output reg                       ex_reg_write,
    output reg                       ex_mem_to_reg,
    output reg                       ex_branch,
    output reg                       ex_branch_ne,
    output reg                       ex_mem_read,
    output reg                       ex_mem_write,
    output reg                       ex_reg_dst,
    output reg                       ex_alu_src,
    output reg                       ex_jal,
    output reg  [ALU_OP_WIDTH-1:0]   ex_alu_op,
    // Barramentos de dados e endereços de saída (estágio EX)
    output reg  [ADDR_WIDTH-1:0]     ex_pc_plus4,
    output reg  [DATA_WIDTH-1:0]     ex_read_data1,
    output reg  [DATA_WIDTH-1:0]     ex_read_data2,
    output reg  [DATA_WIDTH-1:0]     ex_sign_ext_imm,
    output reg  [REG_ADDR_WIDTH-1:0] ex_rs,
    output reg  [REG_ADDR_WIDTH-1:0] ex_rt,
    output reg  [REG_ADDR_WIDTH-1:0] ex_rd,
    output reg  [SHAMT_WIDTH-1:0]    ex_shamt,
    output reg  [FUNCT_WIDTH-1:0]    ex_funct
);

    // Registrador de barreira ID/EX com inserção de bolha (flush) síncrona e reset assíncrono
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ex_reg_write    <= 1'b0;
            ex_mem_to_reg   <= 1'b0;
            ex_branch       <= 1'b0;
            ex_branch_ne    <= 1'b0;
            ex_mem_read     <= 1'b0;
            ex_mem_write    <= 1'b0;
            ex_reg_dst      <= 1'b0;
            ex_alu_src      <= 1'b0;
            ex_jal          <= 1'b0;
            ex_alu_op       <= {ALU_OP_WIDTH{1'b0}};
            ex_pc_plus4     <= {ADDR_WIDTH{1'b0}};
            ex_read_data1   <= {DATA_WIDTH{1'b0}};
            ex_read_data2   <= {DATA_WIDTH{1'b0}};
            ex_sign_ext_imm <= {DATA_WIDTH{1'b0}};
            ex_rs           <= {REG_ADDR_WIDTH{1'b0}};
            ex_rt           <= {REG_ADDR_WIDTH{1'b0}};
            ex_rd           <= {REG_ADDR_WIDTH{1'b0}};
            ex_shamt        <= {SHAMT_WIDTH{1'b0}};
            ex_funct        <= {FUNCT_WIDTH{1'b0}};
        end else if (flush) begin
            ex_reg_write    <= 1'b0;
            ex_mem_to_reg   <= 1'b0;
            ex_branch       <= 1'b0;
            ex_branch_ne    <= 1'b0;
            ex_mem_read     <= 1'b0;
            ex_mem_write    <= 1'b0;
            ex_reg_dst      <= 1'b0;
            ex_alu_src      <= 1'b0;
            ex_jal          <= 1'b0;
            ex_alu_op       <= {ALU_OP_WIDTH{1'b0}};
            ex_pc_plus4     <= {ADDR_WIDTH{1'b0}};
            ex_read_data1   <= {DATA_WIDTH{1'b0}};
            ex_read_data2   <= {DATA_WIDTH{1'b0}};
            ex_sign_ext_imm <= {DATA_WIDTH{1'b0}};
            ex_rs           <= {REG_ADDR_WIDTH{1'b0}};
            ex_rt           <= {REG_ADDR_WIDTH{1'b0}};
            ex_rd           <= {REG_ADDR_WIDTH{1'b0}};
            ex_shamt        <= {SHAMT_WIDTH{1'b0}};
            ex_funct        <= {FUNCT_WIDTH{1'b0}};
        end else begin
            ex_reg_write    <= id_reg_write;
            ex_mem_to_reg   <= id_mem_to_reg;
            ex_branch       <= id_branch;
            ex_branch_ne    <= id_branch_ne;
            ex_mem_read     <= id_mem_read;
            ex_mem_write    <= id_mem_write;
            ex_reg_dst      <= id_reg_dst;
            ex_alu_src      <= id_alu_src;
            ex_jal          <= id_jal;
            ex_alu_op       <= id_alu_op;
            ex_pc_plus4     <= id_pc_plus4;
            ex_read_data1   <= id_read_data1;
            ex_read_data2   <= id_read_data2;
            ex_sign_ext_imm <= id_sign_ext_imm;
            ex_rs           <= id_rs;
            ex_rt           <= id_rt;
            ex_rd           <= id_rd;
            ex_shamt        <= id_shamt;
            ex_funct        <= id_funct;
        end
    end

endmodule
