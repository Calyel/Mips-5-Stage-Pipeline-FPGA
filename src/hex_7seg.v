module hex_7seg #(
    parameter NIBBLE_WIDTH = 4,
    parameter SEG_WIDTH    = 7
)(
    input  wire [NIBBLE_WIDTH-1:0] hex_in,
    input  wire                    blank,
    output reg  [SEG_WIDTH-1:0]    seg_out
);

    // Displays de 7 segmentos da placa Terasic DE2-115 são de anodo comum (ativos em nível BAIXO: 0 = aceso, 1 = apagado)
    // Ordem dos segmentos: seg_out[6:0] = {g, f, e, d, c, b, a}
    always @(*) begin
        if (blank) begin
            seg_out = {SEG_WIDTH{1'b1}};
        end else begin
            case (hex_in)
                4'h0: seg_out = 7'b100_0000;
                4'h1: seg_out = 7'b111_1001;
                4'h2: seg_out = 7'b010_0100;
                4'h3: seg_out = 7'b011_0000;
                4'h4: seg_out = 7'b001_1001;
                4'h5: seg_out = 7'b001_0010;
                4'h6: seg_out = 7'b000_0010;
                4'h7: seg_out = 7'b111_1000;
                4'h8: seg_out = 7'b000_0000;
                4'h9: seg_out = 7'b001_0000;
                4'hA: seg_out = 7'b000_1000;
                4'hB: seg_out = 7'b000_0011;
                4'hC: seg_out = 7'b100_0110;
                4'hD: seg_out = 7'b010_0001;
                4'hE: seg_out = 7'b000_0110;
                4'hF: seg_out = 7'b000_1110;
                default: seg_out = {SEG_WIDTH{1'b1}};
            endcase
        end
    end

endmodule
