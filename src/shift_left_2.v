module shift_left_2 #(
    parameter DATA_WIDTH   = 32,
    parameter SHIFT_AMOUNT = 2
)(
    input  wire [DATA_WIDTH-1:0] in,
    output wire [DATA_WIDTH-1:0] out
);

    // Deslocamento lógico à esquerda parametrizado (padrão: multiplica por 4)
    assign out = in << SHIFT_AMOUNT;

endmodule
