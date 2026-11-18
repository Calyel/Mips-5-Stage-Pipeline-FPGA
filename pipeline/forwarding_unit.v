module forwarding_unit #(
    parameter REG_ADDR_WIDTH = 5,
    parameter FWD_WIDTH      = 2
)(
    input  wire [REG_ADDR_WIDTH-1:0] ex_rs,
    input  wire [REG_ADDR_WIDTH-1:0] ex_rt,
    input  wire [REG_ADDR_WIDTH-1:0] mem_write_reg,
    input  wire                      mem_reg_write,
    input  wire [REG_ADDR_WIDTH-1:0] wb_write_reg,
    input  wire                      wb_reg_write,
    output reg  [FWD_WIDTH-1:0]      forward_a,
    output reg  [FWD_WIDTH-1:0]      forward_b
);

    localparam [REG_ADDR_WIDTH-1:0] ZERO_REG = {REG_ADDR_WIDTH{1'b0}};

    // Codificação de encaminhamento (Patterson & Hennessy):
    // 2'b00 : Operando vem diretamente do banco de registradores (ID/EX)
    // 2'b10 : Operando encaminhado do estágio EX/MEM (prioridade mais recente)
    // 2'b01 : Operando encaminhado do estágio MEM/WB
    always @(*) begin
        // --- Encaminhamento para Operando A (rs) ---
        if (mem_reg_write && (mem_write_reg != ZERO_REG) && (mem_write_reg == ex_rs)) begin
            forward_a = 2'b10;
        end else if (wb_reg_write && (wb_write_reg != ZERO_REG) && (wb_write_reg == ex_rs)) begin
            forward_a = 2'b01;
        end else begin
            forward_a = 2'b00;
        end

        // --- Encaminhamento para Operando B (rt) ---
        if (mem_reg_write && (mem_write_reg != ZERO_REG) && (mem_write_reg == ex_rt)) begin
            forward_b = 2'b10;
        end else if (wb_reg_write && (wb_write_reg != ZERO_REG) && (wb_write_reg == ex_rt)) begin
            forward_b = 2'b01;
        end else begin
            forward_b = 2'b00;
        end
    end

endmodule
