module if_id #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  stall,
    input  wire                  flush,
    input  wire [ADDR_WIDTH-1:0] if_pc_plus4,
    input  wire [DATA_WIDTH-1:0] if_instruction,
    output reg  [ADDR_WIDTH-1:0] id_pc_plus4,
    output reg  [DATA_WIDTH-1:0] id_instruction
);

    // Registrador de barreira IF/ID com suporte a stall (congelamento) e flush (descarte/NOP)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            id_pc_plus4    <= {ADDR_WIDTH{1'b0}};
            id_instruction <= {DATA_WIDTH{1'b0}};
        end else if (flush) begin
            id_pc_plus4    <= {ADDR_WIDTH{1'b0}};
            id_instruction <= {DATA_WIDTH{1'b0}};
        end else if (!stall) begin
            id_pc_plus4    <= if_pc_plus4;
            id_instruction <= if_instruction;
        end
    end

endmodule
