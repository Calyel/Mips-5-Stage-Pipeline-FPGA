module mux #(
    parameter DATA_WIDTH = 32
)(
    input  wire [DATA_WIDTH-1:0] in0,
    input  wire [DATA_WIDTH-1:0] in1,
    input  wire                  sel,
    output wire [DATA_WIDTH-1:0] out
);

    // Multiplexador 2:1 parametrizado (sel = 0 -> in0, sel = 1 -> in1)
    assign out = (sel) ? in1 : in0;

endmodule
