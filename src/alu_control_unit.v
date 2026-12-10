module alu_control_unit #(
    parameter ALU_OP_WIDTH   = 2,
    parameter FUNCT_WIDTH    = 6,
    parameter ALU_CTRL_WIDTH = 4
)(
    input  wire [ALU_OP_WIDTH-1:0]   alu_op,
    input  wire [FUNCT_WIDTH-1:0]    funct,
    output reg  [ALU_CTRL_WIDTH-1:0] alu_control
);

    always @(*) begin
        case (alu_op)
            2'b00: alu_control = 4'b0010; // Soma (lw / sw / addi / addiu)
            2'b01: alu_control = 4'b0110; // Subtração (beq / bne)
            2'b11: alu_control = 4'b0111; // Comparação com sinal (slti)
            2'b10: begin                  // Instruções Tipo R
                case (funct)
                    6'b100000: alu_control = 4'b0010; // add
                    6'b100001: alu_control = 4'b0010; // addu
                    6'b100010: alu_control = 4'b0110; // sub
                    6'b100011: alu_control = 4'b0110; // subu
                    6'b100100: alu_control = 4'b0000; // and
                    6'b100101: alu_control = 4'b0001; // or
                    6'b100111: alu_control = 4'b1100; // nor
                    6'b101010: alu_control = 4'b0111; // slt
                    6'b000000: alu_control = 4'b1000; // sll
                    6'b001000: alu_control = 4'b1001; // jr (desvio indireto por registrador rs)
                    default:   alu_control = 4'b0000;
                endcase
            end
            default: alu_control = {ALU_CTRL_WIDTH{1'b0}};
        endcase
    end

endmodule
