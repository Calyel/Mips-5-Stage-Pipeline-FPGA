module mux3 #(
    parameter DATA_WIDTH = 32,
    parameter SEL_WIDTH  = 2
)(
    input  wire [DATA_WIDTH-1:0] in0,
    input  wire [DATA_WIDTH-1:0] in1,
    input  wire [DATA_WIDTH-1:0] in2,
    input  wire [SEL_WIDTH-1:0]  sel,
    output reg  [DATA_WIDTH-1:0] out
);

    // Multiplexador 3:1 parametrizado (usado para encaminhamento de dados na ALU)
    always @(*) begin
        case (sel)
            2'b00:   out = in0; // Valor original do banco de registradores (ID/EX)
            2'b01:   out = in1; // Valor encaminhado do estágio MEM/WB
            2'b10:   out = in2; // Valor encaminhado do estágio EX/MEM
            default: out = in0;
        endcase
    end

endmodule
