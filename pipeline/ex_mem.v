module ex_mem #(
    parameter DATA_WIDTH     = 32,
    parameter ADDR_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5
)(
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      flush,
    // Sinais de controle de entrada (vindos do estágio EX)
    input  wire                      ex_reg_write,
    input  wire                      ex_mem_to_reg,
    input  wire                      ex_branch,
    input  wire                      ex_branch_ne,
    input  wire                      ex_mem_read,
    input  wire                      ex_mem_write,
    // Barramentos de dados e endereços de entrada (estágio EX)
    input  wire [ADDR_WIDTH-1:0]     ex_pc_branch,
    input  wire                      ex_alu_zero,
    input  wire [DATA_WIDTH-1:0]     ex_alu_result,
    input  wire [DATA_WIDTH-1:0]     ex_write_data,
    input  wire [REG_ADDR_WIDTH-1:0] ex_write_reg,
    // Sinais de controle de saída (propagados ao estágio MEM)
    output reg                       mem_reg_write,
    output reg                       mem_mem_to_reg,
    output reg                       mem_branch,
    output reg                       mem_branch_ne,
    output reg                       mem_mem_read,
    output reg                       mem_mem_write,
    // Barramentos de dados e endereços de saída (estágio MEM)
    output reg  [ADDR_WIDTH-1:0]     mem_pc_branch,
    output reg                       mem_alu_zero,
    output reg  [DATA_WIDTH-1:0]     mem_alu_result,
    output reg  [DATA_WIDTH-1:0]     mem_write_data,
    output reg  [REG_ADDR_WIDTH-1:0] mem_write_reg
);

    // Registrador de barreira EX/MEM com suporte a flush síncrono e reset assíncrono
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mem_reg_write  <= 1'b0;
            mem_mem_to_reg <= 1'b0;
            mem_branch     <= 1'b0;
            mem_branch_ne  <= 1'b0;
            mem_mem_read   <= 1'b0;
            mem_mem_write  <= 1'b0;
            mem_pc_branch  <= {ADDR_WIDTH{1'b0}};
            mem_alu_zero   <= 1'b0;
            mem_alu_result <= {DATA_WIDTH{1'b0}};
            mem_write_data <= {DATA_WIDTH{1'b0}};
            mem_write_reg  <= {REG_ADDR_WIDTH{1'b0}};
        end else if (flush) begin
            mem_reg_write  <= 1'b0;
            mem_mem_to_reg <= 1'b0;
            mem_branch     <= 1'b0;
            mem_branch_ne  <= 1'b0;
            mem_mem_read   <= 1'b0;
            mem_mem_write  <= 1'b0;
            mem_pc_branch  <= {ADDR_WIDTH{1'b0}};
            mem_alu_zero   <= 1'b0;
            mem_alu_result <= {DATA_WIDTH{1'b0}};
            mem_write_data <= {DATA_WIDTH{1'b0}};
            mem_write_reg  <= {REG_ADDR_WIDTH{1'b0}};
        end else begin
            mem_reg_write  <= ex_reg_write;
            mem_mem_to_reg <= ex_mem_to_reg;
            mem_branch     <= ex_branch;
            mem_branch_ne  <= ex_branch_ne;
            mem_mem_read   <= ex_mem_read;
            mem_mem_write  <= ex_mem_write;
            mem_pc_branch  <= ex_pc_branch;
            mem_alu_zero   <= ex_alu_zero;
            mem_alu_result <= ex_alu_result;
            mem_write_data <= ex_write_data;
            mem_write_reg  <= ex_write_reg;
        end
    end

endmodule
