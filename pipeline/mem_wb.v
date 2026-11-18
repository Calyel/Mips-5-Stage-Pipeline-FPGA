module mem_wb #(
    parameter DATA_WIDTH     = 32,
    parameter REG_ADDR_WIDTH = 5
)(
    input  wire                      clk,
    input  wire                      rst,
    // Sinais de controle de entrada (vindos do estágio MEM)
    input  wire                      mem_reg_write,
    input  wire                      mem_mem_to_reg,
    // Barramentos de dados e registrador destino (estágio MEM)
    input  wire [DATA_WIDTH-1:0]     mem_read_data,
    input  wire [DATA_WIDTH-1:0]     mem_alu_result,
    input  wire [REG_ADDR_WIDTH-1:0] mem_write_reg,
    // Sinais de controle de saída (propagados ao estágio WB)
    output reg                       wb_reg_write,
    output reg                       wb_mem_to_reg,
    // Barramentos de dados e registrador destino (estágio WB)
    output reg  [DATA_WIDTH-1:0]     wb_read_data,
    output reg  [DATA_WIDTH-1:0]     wb_alu_result,
    output reg  [REG_ADDR_WIDTH-1:0] wb_write_reg
);

    // Registrador de barreira MEM/WB com reset assíncrono
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wb_reg_write  <= 1'b0;
            wb_mem_to_reg <= 1'b0;
            wb_read_data  <= {DATA_WIDTH{1'b0}};
            wb_alu_result <= {DATA_WIDTH{1'b0}};
            wb_write_reg  <= {REG_ADDR_WIDTH{1'b0}};
        end else begin
            wb_reg_write  <= mem_reg_write;
            wb_mem_to_reg <= mem_mem_to_reg;
            wb_read_data  <= mem_read_data;
            wb_alu_result <= mem_alu_result;
            wb_write_reg  <= mem_write_reg;
        end
    end

endmodule
