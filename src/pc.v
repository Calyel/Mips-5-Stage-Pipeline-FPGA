module pc #(
    parameter ADDR_WIDTH = 32,
    parameter RESET_ADDR = {ADDR_WIDTH{1'b0}}
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire [ADDR_WIDTH-1:0] pc_next,
    output reg  [ADDR_WIDTH-1:0] pc_out
);

    // Atualização síncrona na borda de subida do clock e reset assíncrono
    always @(posedge clk or posedge rst) begin
        if (rst)
            pc_out <= RESET_ADDR;
        else
            pc_out <= pc_next;
    end

endmodule
