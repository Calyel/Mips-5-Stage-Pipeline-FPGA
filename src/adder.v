module adder #(
    parameter DATA_WIDTH = 32
)(
    input  wire [DATA_WIDTH-1:0] a,
    input  wire [DATA_WIDTH-1:0] b,
    output wire [DATA_WIDTH-1:0] y
);

    // Somador combinacional parametrizado (usado para PC + 4 e PC_Branch)
    assign y = a + b;

endmodule
