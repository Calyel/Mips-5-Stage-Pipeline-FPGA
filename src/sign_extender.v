module sign_extender #(
    parameter IN_WIDTH  = 16,
    parameter OUT_WIDTH = 32
)(
    input  wire [IN_WIDTH-1:0]  in,
    output wire [OUT_WIDTH-1:0] out
);

    // Replicação do bit de sinal (MSB) para extensão em complemento de 2
    assign out = {{(OUT_WIDTH - IN_WIDTH){in[IN_WIDTH-1]}}, in};

endmodule
