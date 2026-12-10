module hazard_detection_unit #(
    parameter REG_ADDR_WIDTH = 5
)(
    input  wire [REG_ADDR_WIDTH-1:0] id_rs,
    input  wire [REG_ADDR_WIDTH-1:0] id_rt,
    input  wire [REG_ADDR_WIDTH-1:0] ex_rt,
    input  wire                      ex_mem_read,
    input  wire                      branch_taken,
    input  wire                      ex_jr,
    input  wire                      id_jump,
    output reg                       pc_stall,
    output reg                       if_id_stall,
    output reg                       if_id_flush,
    output reg                       id_ex_flush,
    output reg                       ex_mem_flush
);

    localparam [REG_ADDR_WIDTH-1:0] ZERO_REG = {REG_ADDR_WIDTH{1'b0}};

    wire load_use_hazard;

    // Detecção clássica de conflito Load-Use:
    // Instrução em EX é um lw (ex_mem_read=1) e seu registrador destino (ex_rt)
    // é lido pela instrução imediatamente seguinte no estágio ID (id_rs ou id_rt).
    // Instruções Tipo-J (id_jump=1: j / jal) não leem registradores rs/rt.
    assign load_use_hazard = ex_mem_read &&
                             !id_jump &&
                             (ex_rt != ZERO_REG) &&
                             ((ex_rt == id_rs) || (ex_rt == id_rt));

    always @(*) begin
        pc_stall     = 1'b0;
        if_id_stall  = 1'b0;
        if_id_flush  = 1'b0;
        id_ex_flush  = 1'b0;
        ex_mem_flush = 1'b0;

        if (branch_taken) begin
            // Desvio condicional tomado (beq / bne resolvido em MEM):
            // Descarta as instruções buscadas especulativamente nos estágios IF, ID e EX.
            if_id_flush  = 1'b1;
            id_ex_flush  = 1'b1;
            ex_mem_flush = 1'b1;
        end else if (ex_jr) begin
            // Desvio indireto por registrador (jr resolvido em EX com Forwarding):
            // Descarta as instruções buscadas especulativamente nos estágios IF e ID.
            if_id_flush  = 1'b1;
            id_ex_flush  = 1'b1;
        end else if (load_use_hazard) begin
            // Conflito de dados Load-Use:
            // Congela PC e IF/ID por 1 ciclo e injeta bolha (NOP) em ID/EX.
            pc_stall    = 1'b1;
            if_id_stall = 1'b1;
            id_ex_flush = 1'b1;
        end else if (id_jump) begin
            // Salto incondicional (j / jal) decodificado em ID:
            // Descarta a instrução sequencial buscada em IF.
            if_id_flush = 1'b1;
        end
    end

endmodule
